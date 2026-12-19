import '../domain/habit_progress.dart';
import '../domain/repositories.dart';
import '../domain/scheduled_days.dart';
import '../errors/redacted_failure.dart';
import '../security/life_os_crypto_channel.dart';
import 'app_database.dart';
import 'encrypted_habit_schedule_store.dart';
import 'encrypted_title_store.dart';
import 'planner_schedule_store.dart';

enum ScheduleEditOutcome {
  /// The database acknowledged the commit, but private access ended.
  committedButLocked,

  /// Storage failed at the commit boundary; it may have applied the edit.
  commitUnconfirmed,
}

/// Reveals no record contents. Keep the same opaque IDs and reload under a
/// fresh lease before retrying; do not create a different revision as a retry.
final class ScheduleEditNeedsReload implements Exception {
  const ScheduleEditNeedsReload(this.outcome);

  final ScheduleEditOutcome outcome;

  @override
  String toString() => switch (outcome) {
    ScheduleEditOutcome.committedButLocked =>
      'LifeOS schedule changed; reopen after unlocking',
    ScheduleEditOutcome.commitUnconfirmed =>
      'LifeOS could not confirm the schedule change; reopen before retrying',
  };
}

/// Revision tokens must come from the existing editor snapshot, not from a
/// fresh read after the user has made changes. Zero schedule revision means
/// an explicitly observed absence of a schedule, not an unknown value.
final class ScheduleEditVersion {
  const ScheduleEditVersion({
    required this.titleRevision,
    required this.scheduleRevision,
  });

  final int titleRevision;
  final int scheduleRevision;
}

final class ScheduleEditReceipt {
  const ScheduleEditReceipt({
    required this.recordId,
    required this.scheduleId,
    required this.effective,
    required this.version,
  });

  final RecordId recordId;
  final RecordId scheduleId;
  final LocalDay effective;
  final ScheduleEditVersion version;
}

/// Source-only edits for existing Task/Habit records. A new schedule revision
/// is appended, never edited in place. History overlap checks remain in the
/// respective store. Both store calls use one database, and their inner Drift
/// transactions join the awaited outer write as savepoints. Do not swallow
/// inner failures: a rejected schedule rolls back the optional rename too.
///
/// No active route, notifications, background action or rescheduling side
/// effects are added by this API.
final class ScheduledRecordEditing {
  ScheduledRecordEditing({
    required LifeOsDatabase database,
    required RecordCrypto crypto,
    DateTime Function()? clock,
  }) : _db = database,
       _taskTitles = EncryptedTitleStore(
         database: database,
         crypto: crypto,
         kind: PrivateTitleKind.task,
         clock: clock,
       ),
       _habitTitles = EncryptedTitleStore(
         database: database,
         crypto: crypto,
         kind: PrivateTitleKind.habit,
         clock: clock,
       ),
       _plannerSchedules = PlannerScheduleStore(
         database: database,
         crypto: crypto,
         clock: clock,
       ),
       _habitSchedules = EncryptedHabitScheduleStore(
         database: database,
         crypto: crypto,
         clock: clock,
       );

  final LifeOsDatabase _db;
  final EncryptedTitleStore _taskTitles;
  final EncryptedTitleStore _habitTitles;
  final PlannerScheduleStore _plannerSchedules;
  final EncryptedHabitScheduleStore _habitSchedules;

  Future<ScheduleEditReceipt> editTask(
    PrivateAccessLease lease, {
    required RecordId taskId,
    required RecordId newScheduleId,
    required ScheduleEditVersion expected,
    required LocalDay effective,
    required ScheduledDays schedule,
    String? newTitle,
  }) => _edit(lease, () async {
    final titleRev = await _applyTitle(
      lease,
      _taskTitles,
      taskId,
      expected.titleRevision,
      newTitle,
    );
    final scheduleRev = await _plannerSchedules.appendRevision(
      lease,
      taskId: taskId,
      revisionId: newScheduleId,
      expectedPrevious: expected.scheduleRevision,
      effectiveFrom: effective,
      rule: schedule,
    );
    return ScheduleEditReceipt(
      recordId: taskId,
      scheduleId: newScheduleId,
      effective: effective,
      version: ScheduleEditVersion(
        titleRevision: titleRev,
        scheduleRevision: scheduleRev,
      ),
    );
  });

  Future<ScheduleEditReceipt> editHabit(
    PrivateAccessLease lease, {
    required RecordId habitId,
    required RecordId newScheduleId,
    required ScheduleEditVersion expected,
    required LocalDay effective,
    required ScheduledDays schedule,
    required HabitTarget target,
    Set<LocalDay> restDays = const {},
    bool paused = false,
    String? newTitle,
  }) {
    final rests = Set<LocalDay>.unmodifiable(restDays);
    return _edit(lease, () async {
      final titleRev = await _applyTitle(
        lease,
        _habitTitles,
        habitId,
        expected.titleRevision,
        newTitle,
      );
      final head = await _habitSchedules.append(
        lease,
        habitId: habitId,
        revisionId: newScheduleId,
        expectedPrevious: expected.scheduleRevision,
        effective: effective,
        schedule: schedule,
        target: target,
        restDays: rests,
        paused: paused,
      );
      return ScheduleEditReceipt(
        recordId: habitId,
        scheduleId: head.id,
        effective: head.effective,
        version: ScheduleEditVersion(
          titleRevision: titleRev,
          scheduleRevision: head.revision,
        ),
      );
    });
  }

  Future<int> _applyTitle(
    PrivateAccessLease lease,
    EncryptedTitleStore store,
    RecordId id,
    int expected,
    String? proposed,
  ) async {
    final current = await store.read(lease, id);
    lease.requireActive();
    if (current == null || current.revision != expected) {
      throw const PrivateTitleConflict();
    }
    if (proposed == null || proposed.trim() == current.title) {
      return current.revision;
    }
    final edited = await store.rename(
      lease,
      id: id,
      expectedRevision: expected,
      title: proposed,
    );
    return edited.revision;
  }

  Future<ScheduleEditReceipt> _edit(
    PrivateAccessLease lease,
    Future<ScheduleEditReceipt> Function() write,
  ) async {
    lease.requireActive();
    var commitBoundaryReached = false;
    final ScheduleEditReceipt result;
    try {
      result = await _db.transaction(() async {
        lease.requireActive();
        final pending = await write();
        lease.requireActive();
        commitBoundaryReached = true;
        return pending;
      });
    } catch (failure) {
      if (commitBoundaryReached) {
        throw const ScheduleEditNeedsReload(
          ScheduleEditOutcome.commitUnconfirmed,
        );
      }
      if (failure is RedactedFailure ||
          failure is PrivateTitleConflict ||
          failure is PlannerScheduleConflict ||
          failure is HabitScheduleConflict) {
        rethrow;
      }
      throw const RedactedFailure(FailureCode.ioFailure);
    }
    try {
      lease.requireActive();
    } catch (_) {
      throw const ScheduleEditNeedsReload(
        ScheduleEditOutcome.committedButLocked,
      );
    }
    return result;
  }
}
