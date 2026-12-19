import 'package:flutter/foundation.dart';

import '../../core/database/encrypted_title_store.dart';
import '../../core/database/encrypted_water_log_store.dart';
import '../../core/domain/repositories.dart';
import '../../core/domain/water_tracking.dart';
import '../bootstrap/private_access_runtime.dart';

enum WaterQuickAddState {
  locked,
  ready,
  invalidAmount,
  unavailable,
  saving,
  unconfirmed,
  conflictingEntry,
  checking,
  saved,
  existingEntry,
  notRecorded,
}

/// Staged private Quick Add binding. The UI owns its text-field lifecycle
/// and must clear it on [WaterQuickAddState.locked]. This controller does not
/// open routes, persist drafts, initialize keys, or prescribe a water goal.
/// Retain this instance across screen closures/relock while a save is in
/// flight. An opaque ID is retained in memory only, not across process death.
/// The private runtime supplies verified record authorization and revokes an
/// in-flight draft on lock/background as well as at every awaited boundary.
final class WaterQuickAddController extends ChangeNotifier {
  WaterQuickAddController({
    required EncryptedWaterLogStore store,
    required PrivateAccessRuntime access,
    required RecordId Function() newOpaqueId,
  }) : _store = store,
       _access = access,
       _newOpaqueId = newOpaqueId {
    _access.recordChanges.addListener(_checkLease);
  }

  final EncryptedWaterLogStore _store;
  final PrivateAccessRuntime _access;
  final RecordId Function() _newOpaqueId;

  WaterQuickAddState _state = WaterQuickAddState.locked;
  PrivateAccessLease? _lease;
  WaterLogEntry? _draft;
  RecordId? _pendingId;
  bool _operation = false;
  bool _disposed = false;

  WaterQuickAddState get state => _state;
  bool get hasUnconfirmedEntry => _pendingId != null;
  bool get isBusy => _operation;
  bool get canRetry =>
      !_operation && _draft != null && _state == WaterQuickAddState.unconfirmed;

  /// Bind only after an external successful unlock. A new generation never
  /// inherits input text. Keep only the opaque lookup ID for an uncertain
  /// save, so a fresh entry cannot silently duplicate it after relocking.
  void bindUnlockedSession() {
    if (_disposed) return;
    _checkLease();
    if (_lease != null) return;
    try {
      _lease = _access.requireRecordsLease();
      _set(
        _pendingId == null
            ? WaterQuickAddState.ready
            : WaterQuickAddState.unconfirmed,
      );
    } catch (_) {
      _dropPrivateDraft();
    }
  }

  Future<void> add({
    required String amount,
    required WaterUnit unit,
    required LocalDay recordedDay,
  }) async {
    final lease = _activeLease();
    if (lease == null || _operation || _pendingId != null) return;

    final WaterAmount parsed;
    try {
      parsed = WaterAmount.parse(amount, unit);
    } on FormatException {
      _set(WaterQuickAddState.invalidAmount);
      return;
    }

    final RecordId id;
    try {
      id = _newOpaqueId();
    } catch (_) {
      _set(WaterQuickAddState.unavailable);
      return;
    }

    final entry = WaterLogEntry(
      id: id,
      recordedDay: recordedDay,
      amount: parsed,
    );
    _pendingId = id;
    _draft = entry;
    await _save(lease, entry);
  }

  /// Retain the exact original ID/day/amount; never generate an ID on retry.
  /// After lock, the draft is no longer available, so use [checkPending].
  Future<void> retry() async {
    final lease = _activeLease();
    final entry = _draft;
    if (lease == null ||
        entry == null ||
        _operation ||
        _state != WaterQuickAddState.unconfirmed) {
      return;
    }
    await _save(lease, entry);
  }

  /// Re-read after an ambiguous completion. Only report whether a row exists
  /// when the original draft is gone, not whether its value matched. No
  /// lookup may run while the original save is still in flight.
  Future<void> checkPending() async {
    final lease = _activeLease();
    final id = _pendingId;
    if (lease == null || id == null || _operation) return;
    _operation = true;
    _set(WaterQuickAddState.checking);
    try {
      final stored = await _store.read(lease, id);
      if (!_stillCurrent(lease)) return;
      _draft = null;
      _pendingId = null;
      _set(
        stored == null
            ? WaterQuickAddState.notRecorded
            : WaterQuickAddState.existingEntry,
      );
    } catch (_) {
      if (_stillCurrent(lease)) _set(WaterQuickAddState.unconfirmed);
    } finally {
      _finish();
    }
  }

  Future<void> _save(PrivateAccessLease lease, WaterLogEntry entry) async {
    _operation = true;
    _set(WaterQuickAddState.saving);
    try {
      await _store.create(lease, entry);
      if (!_stillCurrent(lease)) return;
      _pendingId = null;
      _draft = null;
      _set(WaterQuickAddState.saved);
    } on WaterLogConflict {
      if (_stillCurrent(lease)) {
        _draft = null;
        _set(WaterQuickAddState.conflictingEntry);
      }
    } catch (_) {
      // A write failure can occur after a durable commit. Do not report
      // "not saved" or allow a new ID before recovery.
      if (_stillCurrent(lease)) _set(WaterQuickAddState.unconfirmed);
    } finally {
      _finish();
    }
  }

  void _finish() {
    _operation = false;
    if (!_disposed) notifyListeners();
  }

  PrivateAccessLease? _activeLease() {
    if (_disposed) return null;
    _checkLease();
    return _lease;
  }

  bool _stillCurrent(PrivateAccessLease captured) =>
      identical(_activeLease(), captured);

  void _checkLease() {
    if (_disposed) return;
    final lease = _lease;
    if (lease == null) return;
    try {
      if (!identical(_access.requireRecordsLease(), lease)) {
        _dropPrivateDraft();
      }
    } catch (_) {
      _dropPrivateDraft();
    }
  }

  void _dropPrivateDraft() {
    _lease = null;
    _draft = null;
    _set(WaterQuickAddState.locked);
  }

  void _set(WaterQuickAddState next) {
    if (_disposed || next == _state) return;
    _state = next;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _access.recordChanges.removeListener(_checkLease);
    _lease = null;
    _draft = null;
    _pendingId = null;
    super.dispose();
  }
}
