import 'package:flutter/foundation.dart';

import '../../core/database/encrypted_title_store.dart' show PrivateAccessLease;
import '../../core/database/planner_schedule_store.dart';
import '../../core/domain/repositories.dart';
import '../../core/errors/redacted_failure.dart';
import '../bootstrap/private_access_runtime.dart';

enum PlannerCompletionState {
  locked,
  loading,
  notScheduled,
  open,
  completed,
  saving,
  changedReload,
  unconfirmedReload,
  unavailable,
}

/// Inactive per-selection controller. Access comes only from the approved
/// record runtime. A conflict or uncertain save clears the old transition
/// target; the caller must refresh before offering another explicit action.
/// No schedule data is exposed while a private lease is unavailable.
final class PlannerCompletionController extends ChangeNotifier {
  PlannerCompletionController({
    required PrivateAccessRuntime access,
    required PlannerScheduleStore store,
    required RecordId Function() newOpaqueId,
  }) : _access = access,
       _store = store,
       _newOpaqueId = newOpaqueId {
    _access.recordChanges.addListener(_checkApproval);
  }

  final PrivateAccessRuntime _access;
  final PlannerScheduleStore _store;
  final RecordId Function() _newOpaqueId;

  PlannerCompletionTarget? _target;
  Object? _actionToken;
  PrivateAccessLease? _lease;
  PlannerCompletionState _state = PlannerCompletionState.locked;
  bool _busy = false;
  bool _disposed = false;

  PlannerCompletionState get state => _state;
  bool get isBusy => _busy;

  /// Capture this opaque token with the user's visible action. A queued old
  /// callback cannot change a different or newly loaded display snapshot.
  Object? get actionToken {
    final lease = _lease;
    return !_busy && lease != null && _current(lease) ? _actionToken : null;
  }

  /// Refresh a single chosen task/day. Never creates an occurrence.
  Future<void> load({required RecordId taskId, required LocalDay day}) async {
    if (_disposed || _busy) return;
    final PrivateAccessLease lease;
    try {
      lease = _access.requireRecordsLease();
    } catch (_) {
      _lock();
      return;
    }
    _lease = lease;
    _target = null;
    _actionToken = null;
    _busy = true;
    _publish(PlannerCompletionState.loading);
    var status = PlannerCompletionState.unavailable;
    PlannerCompletionTarget? target;
    if (_current(lease)) {
      try {
        target = await _store.readCompletionTarget(
          lease,
          taskId: taskId,
          day: day,
        );
        status = _readState(target);
      } catch (_) {
        // Do not treat damaged/inaccessible state as a missing task.
      }
    }
    _finish(lease, status, target);
  }

  /// A UI presents the chosen state and calls with the user's explicit intent.
  /// It must never send a blind toggle or automatically replay after unlock.
  Future<void> setCompleted({
    required Object token,
    required bool completed,
  }) async {
    if (_disposed || _busy || !identical(token, _actionToken)) return;
    final target = _target;
    final lease = _lease;
    if (target == null || lease == null) return;
    if (!_current(lease)) {
      _lock();
      return;
    }
    if (target.isCompleted == completed) return;
    _busy = true;
    _actionToken = null;
    _publish(PlannerCompletionState.saving);
    var status = PlannerCompletionState.unavailable;
    PlannerCompletionTarget? saved;
    if (_current(lease)) {
      RecordId? newId;
      var ready = true;
      if (target.occurrence == null) {
        try {
          newId = _newOpaqueId();
        } catch (_) {
          ready = false;
        }
      }
      if (ready && _current(lease)) {
        try {
          saved = await _store.applyCompletionTarget(
            lease,
            expected: target,
            completed: completed,
            newOccurrenceId: newId,
          );
          status = _readState(saved);
        } on PlannerScheduleConflict {
          status = PlannerCompletionState.changedReload;
        } on RedactedFailure catch (failure) {
          status = failure.code == FailureCode.permissionDenied
              ? PlannerCompletionState.locked
              : PlannerCompletionState.unconfirmedReload;
        } catch (_) {
          status = PlannerCompletionState.unconfirmedReload;
        }
      }
    }
    _finish(lease, status, saved);
  }

  static PlannerCompletionState _readState(PlannerCompletionTarget? target) =>
      target == null
      ? PlannerCompletionState.notScheduled
      : target.isCompleted
      ? PlannerCompletionState.completed
      : PlannerCompletionState.open;

  bool _current(PrivateAccessLease lease) {
    if (_disposed || !identical(lease, _lease)) return false;
    try {
      return identical(lease, _access.requireRecordsLease());
    } catch (_) {
      return false;
    }
  }

  void _checkApproval() {
    final lease = _lease;
    if (lease != null && !_current(lease)) _lock();
  }

  void _finish(
    PrivateAccessLease lease,
    PlannerCompletionState status,
    PlannerCompletionTarget? target,
  ) {
    _busy = false;
    if (_disposed) return;
    if (!_current(lease) || status == PlannerCompletionState.locked) {
      _lock();
      return;
    }
    _target = target;
    _actionToken = target == null ? null : Object();
    _publish(status);
  }

  void _lock() {
    _lease = null;
    _target = null;
    _actionToken = null;
    _publish(PlannerCompletionState.locked);
  }

  void _publish(PlannerCompletionState state) {
    if (_disposed) return;
    _state = state;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _access.recordChanges.removeListener(_checkApproval);
    _lease = null;
    _target = null;
    _actionToken = null;
    super.dispose();
  }
}
