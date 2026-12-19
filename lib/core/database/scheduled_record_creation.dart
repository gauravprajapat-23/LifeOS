import '../domain/habit_progress.dart';
import '../domain/repositories.dart';
import '../domain/scheduled_days.dart';
import '../errors/redacted_failure.dart';
import '../security/life_os_crypto_channel.dart';
import 'app_database.dart';
import 'encrypted_habit_schedule_store.dart';
import 'encrypted_title_store.dart';
import 'planner_schedule_store.dart';

enum ScheduleCreationVisibility {
  /// The database acknowledged both writes, but the original lease was lost.
  committedButLocked,

  /// Both writes reached the outer transaction's commit boundary. The storage
  /// layer reported an error, so the caller cannot safely infer its outcome.
  commitUnconfirmed,
}

/// Contains no title, schedule data or original storage/authentication error.
/// The caller already owns the opaque IDs; keep them until reconciliation and
/// check the saved record under a new lease rather than creating new IDs.
final class ScheduleCreationNeedsRecheck implements Exception {
  const ScheduleCreationNeedsRecheck(this.visibility);

  final ScheduleCreationVisibility visibility;

  @override
  String toString() => switch (visibility) {
    ScheduleCreationVisibility.committedButLocked =>
      'LifeOS record saved; reopen after unlocking',
    ScheduleCreationVisibility.commitUnconfirmed =>
      'LifeOS save could not be confirmed; reopen before retrying',
  };
}

/// The acknowledged first schedule ID is the caller-generated [scheduleId].
/// Both its revision and the title snapshot describe the same creation.
final class ScheduledCreationReceipt {
  const ScheduledCreationReceipt({
    required this.record,
    required this.scheduleId,
    required this.scheduleRevision,
    required this.effective,
  });

  final PrivateTitleSnapshot record;
  final RecordId scheduleId;
  final int scheduleRevision;
  final LocalDay effective;
}

/// Source-only Task/Habit creation for a future private editor.
///
/// Every adapter is built from this same Drift database instance. Its inner
/// transactions join the awaited outer transaction as savepoints on the
/// production NativeDatabase. If the schedule fails, the error escapes and
/// the title insertion rolls back with it. Never catch a nested write error
/// inside the outer transaction. No occurrence, notification or route is
/// created here.
final class ScheduledRecordCreation {
  ScheduledRecordCreation({
    required LifeOsDatabase database,
    required RecordCrypto crypto,
    DateTime Function()? clock,
  }) : _database = database,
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

  final LifeOsDatabase _database;
  final EncryptedTitleStore _taskTitles;
  final EncryptedTitleStore _habitTitles;
  final PlannerScheduleStore _plannerSchedules;
  final EncryptedHabitScheduleStore _habitSchedules;

  Future<ScheduledCreationReceipt> createTask(
    PrivateAccessLease lease, {
    required RecordId taskId,
    required RecordId scheduleId,
    required String title,
    required LocalDay effective,
    required ScheduledDays schedule,
  }) => _create(lease, () async {
    final record = await _taskTitles.create(lease, id: taskId, title: title);
    final revision = await _plannerSchedules.appendRevision(
      lease,
      taskId: taskId,
      revisionId: scheduleId,
      expectedPrevious: 0,
      effectiveFrom: effective,
      rule: schedule,
    );
    return ScheduledCreationReceipt(
      record: record,
      scheduleId: scheduleId,
      scheduleRevision: revision,
      effective: effective,
    );
  });

  Future<ScheduledCreationReceipt> createHabit(
    PrivateAccessLease lease, {
    required RecordId habitId,
    required RecordId scheduleId,
    required String title,
    required LocalDay effective,
    required ScheduledDays schedule,
    required HabitTarget target,
    Set<LocalDay> restDays = const {},
    bool paused = false,
  }) {
    final selectedRestDays = Set<LocalDay>.unmodifiable(restDays);
    return _create(lease, () async {
      final record = await _habitTitles.create(
        lease,
        id: habitId,
        title: title,
      );
      final head = await _habitSchedules.append(
        lease,
        habitId: habitId,
        revisionId: scheduleId,
        expectedPrevious: 0,
        effective: effective,
        schedule: schedule,
        target: target,
        restDays: selectedRestDays,
        paused: paused,
      );
      return ScheduledCreationReceipt(
        record: record,
        scheduleId: head.id,
        scheduleRevision: head.revision,
        effective: head.effective,
      );
    });
  }

  Future<ScheduledCreationReceipt> _create(
    PrivateAccessLease lease,
    Future<ScheduledCreationReceipt> Function() work,
  ) async {
    lease.requireActive();
    var atCommitBoundary = false;
    final ScheduledCreationReceipt receipt;
    try {
      receipt = await _database.transaction(() async {
        lease.requireActive();
        final pending = await work();
        lease.requireActive();
        atCommitBoundary = true;
        return pending;
      });
    } catch (failure) {
      if (atCommitBoundary) {
        throw const ScheduleCreationNeedsRecheck(
          ScheduleCreationVisibility.commitUnconfirmed,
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
      throw const ScheduleCreationNeedsRecheck(
        ScheduleCreationVisibility.committedButLocked,
      );
    }
    return receipt;
  }
}
