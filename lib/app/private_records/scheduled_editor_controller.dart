import '../../core/database/encrypted_habit_schedule_store.dart';
import '../../core/database/encrypted_title_store.dart';
import '../../core/database/planner_schedule_store.dart';
import '../../core/database/scheduled_record_creation.dart';
import '../../core/database/scheduled_record_editing.dart';
import '../../core/domain/habit_progress.dart';
import '../../core/domain/repositories.dart';
import '../../core/domain/scheduled_days.dart';
import '../../core/errors/redacted_failure.dart';

enum ScheduledEditorKind { task, habit }

enum ScheduledEditorSave {
  saved,
  busy,
  invalidDraft,
  accessLost,
  conflictReload,
  savedWhileLocked,
  outcomeNeedsReload,
  closed,
}

/// Value types let an editor submit one immutable snapshot at a time. No
/// controller field retains draft titles or decrypted schedule information.
sealed class ScheduledEditorDraft {
  const ScheduledEditorDraft({
    required this.effective,
    required this.schedule,
    this.title,
  });

  final LocalDay effective;
  final ScheduledDays schedule;
  final String? title;
}

final class TaskEditorDraft extends ScheduledEditorDraft {
  const TaskEditorDraft({
    required super.effective,
    required super.schedule,
    super.title,
  });
}

final class HabitEditorDraft extends ScheduledEditorDraft {
  HabitEditorDraft({
    required super.effective,
    required super.schedule,
    required this.target,
    Set<LocalDay> restDays = const {},
    this.paused = false,
    super.title,
  }) : restDays = Set<LocalDay>.unmodifiable(restDays);

  final HabitTarget target;
  final Set<LocalDay> restDays;
  final bool paused;
}

/// Inactive editor action binding. One instance belongs to one editor,
/// record ID, attempt ID and original authenticated lease. A future route
/// owner must close it on disposal/lock and re-open through a fresh read
/// before retrying an ambiguous write; it must never mint new IDs on retry.
final class ScheduledEditorController {
  ScheduledEditorController.forCreate({
    required ScheduledRecordCreation service,
    required PrivateAccessLease lease,
    required this.kind,
    required this.recordId,
    required this.scheduleId,
  }) : _creation = service,
       _editing = null,
       _lease = lease,
       _expected = null;

  ScheduledEditorController.forEdit({
    required ScheduledRecordEditing service,
    required PrivateAccessLease lease,
    required this.kind,
    required this.recordId,
    required this.scheduleId,
    required ScheduleEditVersion expected,
  }) : _creation = null,
       _editing = service,
       _lease = lease,
       _expected = expected;

  final ScheduledRecordCreation? _creation;
  final ScheduledRecordEditing? _editing;
  final PrivateAccessLease _lease;
  final ScheduleEditVersion? _expected;
  final ScheduledEditorKind kind;
  final RecordId recordId;
  final RecordId scheduleId;
  bool _closed = false;
  bool _busy = false;

  bool get busy => _busy;

  /// Does not cancel a commit already in progress. Any acknowledged result
  /// after closing is non-private and must not restore a dismissed editor.
  void close() => _closed = true;

  Future<ScheduledEditorSave> save(ScheduledEditorDraft draft) async {
    if (_closed) return ScheduledEditorSave.closed;
    if (_busy) return ScheduledEditorSave.busy;
    if (!_hasAccess()) return _finish(ScheduledEditorSave.accessLost);
    if ((draft is HabitEditorDraft) != (kind == ScheduledEditorKind.habit) ||
        (_creation != null && (draft.title?.trim() ?? '').isEmpty)) {
      return ScheduledEditorSave.invalidDraft;
    }

    _busy = true;
    try {
      await _write(draft);
      return _finish(
        _hasAccess()
            ? ScheduledEditorSave.saved
            : ScheduledEditorSave.savedWhileLocked,
      );
    } on ScheduleCreationNeedsRecheck catch (error) {
      return _finish(
        error.visibility == ScheduleCreationVisibility.committedButLocked
            ? ScheduledEditorSave.savedWhileLocked
            : ScheduledEditorSave.outcomeNeedsReload,
      );
    } on ScheduleEditNeedsReload catch (error) {
      return _finish(
        error.outcome == ScheduleEditOutcome.committedButLocked
            ? ScheduledEditorSave.savedWhileLocked
            : ScheduledEditorSave.outcomeNeedsReload,
      );
    } on PrivateTitleConflict {
      return _conflict();
    } on PlannerScheduleConflict {
      return _conflict();
    } on HabitScheduleConflict {
      return _conflict();
    } on RedactedFailure catch (error) {
      if (!_hasAccess()) return _finish(ScheduledEditorSave.accessLost);
      if (error.code == FailureCode.invalidInput) {
        return ScheduledEditorSave.invalidDraft;
      }
      return _finish(ScheduledEditorSave.outcomeNeedsReload);
    } catch (_) {
      return _finish(ScheduledEditorSave.outcomeNeedsReload);
    } finally {
      _busy = false;
    }
  }

  ScheduledEditorSave _conflict() => _finish(
    _hasAccess()
        ? ScheduledEditorSave.conflictReload
        : ScheduledEditorSave.accessLost,
  );

  ScheduledEditorSave _finish(ScheduledEditorSave result) {
    _closed = true;
    return result;
  }

  bool _hasAccess() {
    if (_closed) return false;
    try {
      _lease.requireActive();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> _write(ScheduledEditorDraft draft) async {
    final creation = _creation;
    if (creation != null) {
      switch (draft) {
        case TaskEditorDraft():
          await creation.createTask(
            _lease,
            taskId: recordId,
            scheduleId: scheduleId,
            title: draft.title!,
            effective: draft.effective,
            schedule: draft.schedule,
          );
        case HabitEditorDraft():
          await creation.createHabit(
            _lease,
            habitId: recordId,
            scheduleId: scheduleId,
            title: draft.title!,
            effective: draft.effective,
            schedule: draft.schedule,
            target: draft.target,
            restDays: draft.restDays,
            paused: draft.paused,
          );
      }
      return;
    }
    final editing = _editing!;
    final expected = _expected!;
    switch (draft) {
      case TaskEditorDraft():
        await editing.editTask(
          _lease,
          taskId: recordId,
          newScheduleId: scheduleId,
          expected: expected,
          effective: draft.effective,
          schedule: draft.schedule,
          newTitle: draft.title,
        );
      case HabitEditorDraft():
        await editing.editHabit(
          _lease,
          habitId: recordId,
          newScheduleId: scheduleId,
          expected: expected,
          effective: draft.effective,
          schedule: draft.schedule,
          newTitle: draft.title,
          target: draft.target,
          restDays: draft.restDays,
          paused: draft.paused,
        );
    }
  }
}
