import 'package:flutter/foundation.dart';

import '../../core/database/encrypted_sleep_store.dart';
import '../../core/database/encrypted_title_store.dart' show PrivateAccessLease;
import '../../core/domain/recorded_sleep_duration.dart';
import '../../core/domain/repositories.dart';
import '../../core/errors/redacted_failure.dart';
import '../bootstrap/private_access_runtime.dart';

enum SleepEntryStatus {
  idle,
  staged,
  saving,
  saved,
  retryRequired,
  locked,
  conflict,
  capacity,
  reconciliationRequired,
  reconciling,
  recordFound,
  recordAbsent,
}

/// Staged Sleep entry controller. The caller must provide actual UTC instants
/// and timezone metadata resolved at each endpoint; no ambiguous wall time is
/// parsed here. Neither route nor private-access activation is supplied here.
///
/// The controller does not publish the draft or saved record to subscribers.
final class SleepEntryController extends ChangeNotifier {
  SleepEntryController({
    required PrivateAccessRuntime access,
    required EncryptedSleepStore store,
  }) : _access = access,
       _store = store {
    _access.recordChanges.addListener(_onAccessChanged);
  }

  final PrivateAccessRuntime _access;
  final EncryptedSleepStore _store;
  PrivateAccessLease? _lease;
  RecordedSleepSession? _draft;
  // Kept in this controller only, never exposed or persisted across disposal.
  RecordId? _pendingId;
  bool _attempted = false;
  bool _inFlight = false;
  bool _disposed = false;
  SleepEntryStatus _status = SleepEntryStatus.idle;

  SleepEntryStatus get status => _status;

  /// Lets staged views hide input immediately without exposing a lease.
  Listenable get accessChanges => _access.recordChanges;

  bool get hasApprovedAccess {
    if (_disposed) return false;
    try {
      _access.requireRecordsLease();
      return true;
    } catch (_) {
      return false;
    }
  }

  bool get isBusy => _inFlight;
  bool get canStartEntry =>
      hasApprovedAccess &&
      !_inFlight &&
      !_attempted &&
      _draft == null &&
      _pendingId == null;

  /// [id] must be allocated once for this logical entry. Keep it stable for
  /// retries; allocate a different ID only for a genuinely different record.
  void stage({
    required RecordId id,
    required DateTime startedUtc,
    required DateTime endedUtc,
    required RecordedSleepZone startZone,
    required RecordedSleepZone endZone,
    required SleepSessionKind kind,
  }) {
    if (_disposed || _inFlight || _attempted || _pendingId != null) {
      throw StateError('Sleep draft cannot be replaced right now');
    }
    final lease = _access.requireRecordsLease();
    final draft = RecordedSleepSession(
      id: id,
      startedUtc: startedUtc,
      endedUtc: endedUtc,
      startZone: startZone,
      endZone: endZone,
      kind: kind,
    );
    lease.requireActive();
    _lease = lease;
    _draft = draft;
    _set(SleepEntryStatus.staged);
  }

  /// A permitted retry submits exactly the same immutable draft. A transient
  /// error can follow a commit, so only an exact retry may proceed in this
  /// controller after an ambiguous failure.
  Future<SleepEntryStatus> save() async {
    if (_disposed) return SleepEntryStatus.locked;
    if (_inFlight) return SleepEntryStatus.saving;
    final draft = _draft;
    final lease = _lease;
    if (draft == null ||
        lease == null ||
        (_status != SleepEntryStatus.staged &&
            _status != SleepEntryStatus.retryRequired)) {
      return _status;
    }
    if (!_stillApproved(lease)) {
      _clearLocked();
      return SleepEntryStatus.locked;
    }
    _attempted = true;
    _inFlight = true;
    _set(SleepEntryStatus.saving);
    // A synchronous listener can dispose or revoke the controller.
    if (_disposed || !identical(_draft, draft) || !_stillApproved(lease)) {
      _inFlight = false;
      if (!_disposed) _clearLocked();
      return SleepEntryStatus.locked;
    }

    _pendingId = draft.id;
    var result = SleepEntryStatus.retryRequired;
    try {
      await _store.create(lease, draft);
      result = SleepEntryStatus.saved;
    } on SleepStorageConflict {
      result = SleepEntryStatus.conflict;
    } on SleepDayCoverageExceeded {
      result = SleepEntryStatus.capacity;
    } on RedactedFailure catch (failure) {
      if (failure.code == FailureCode.permissionDenied) {
        result = SleepEntryStatus.locked;
      }
    } catch (_) {
      // Never expose raw exceptions or private data.
    } finally {
      _inFlight = false;
    }

    if (_disposed) return SleepEntryStatus.locked;
    if (result == SleepEntryStatus.locked ||
        !identical(_draft, draft) ||
        !_stillApproved(lease)) {
      _clearLocked();
      _offerReconciliation();
      return SleepEntryStatus.locked;
    }

    if (result != SleepEntryStatus.retryRequired) {
      // Success or a definite conflict/capacity refusal has no retry payload.
      _draft = null;
      _pendingId = null;
      _attempted = false;
    }
    _set(result);
    return !_disposed && identical(_lease, lease) && _stillApproved(lease)
        ? result
        : SleepEntryStatus.locked;
  }

  /// After a lock cleared an uncertain draft, check its opaque ID with a
  /// fresh approved lease. Presence alone does not prove payload equality.
  Future<SleepEntryStatus> reconcilePending() async {
    if (_disposed) return SleepEntryStatus.locked;
    if (_inFlight || _draft != null) return _status;
    final id = _pendingId;
    if (id == null) return _status;
    final PrivateAccessLease lease;
    try {
      lease = _access.requireRecordsLease();
    } catch (_) {
      _clearLocked();
      return SleepEntryStatus.locked;
    }
    _lease = lease;
    _inFlight = true;
    _set(SleepEntryStatus.reconciling);
    var result = SleepEntryStatus.reconciliationRequired;
    try {
      if (!_disposed && _stillApproved(lease)) {
        final found = await _store.containsRecordedSession(lease, id);
        result = found
            ? SleepEntryStatus.recordFound
            : SleepEntryStatus.recordAbsent;
      }
    } catch (_) {
      // An unreadable or unauthenticated row is not evidence of absence.
    } finally {
      _inFlight = false;
    }
    if (_disposed) return SleepEntryStatus.locked;
    if (_pendingId != id ||
        !identical(_lease, lease) ||
        !_stillApproved(lease)) {
      _clearLocked();
      return SleepEntryStatus.locked;
    }
    if (result == SleepEntryStatus.recordFound ||
        result == SleepEntryStatus.recordAbsent) {
      _pendingId = null;
    }
    _set(result);
    return !_disposed && identical(_lease, lease) && _stillApproved(lease)
        ? result
        : SleepEntryStatus.locked;
  }

  void discardUnsubmitted() {
    if (_disposed || _inFlight || _attempted || _draft == null) return;
    _draft = null;
    _set(SleepEntryStatus.idle);
  }

  bool _stillApproved(PrivateAccessLease lease) {
    try {
      return identical(lease, _access.requireRecordsLease());
    } catch (_) {
      return false;
    }
  }

  void _onAccessChanged() {
    final lease = _lease;
    if (lease != null && !_stillApproved(lease)) _clearLocked();
    _offerReconciliation();
  }

  void _offerReconciliation() {
    if (!_disposed && _pendingId != null && _draft == null && !_inFlight) {
      try {
        final lease = _access.requireRecordsLease();
        _lease = lease;
        _set(SleepEntryStatus.reconciliationRequired);
      } catch (_) {
        // Do not show recovery outcomes or restore a draft while locked.
      }
    }
  }

  void _clearLocked() {
    _lease = null;
    _draft = null;
    _attempted = false;
    _set(SleepEntryStatus.locked);
  }

  void _set(SleepEntryStatus value) {
    if (_disposed || _status == value) return;
    _status = value;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _access.recordChanges.removeListener(_onAccessChanged);
    _lease = null;
    _draft = null;
    _pendingId = null;
    _attempted = false;
    super.dispose();
  }
}
