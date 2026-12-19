part of 'planner_schedule_store.dart';

/// A complete date-only Planner count, without private text, IDs or schedule
/// details. Outstanding includes due recurrence dates not materialized yet.
final class PlannerDueDay {
  const PlannerDueDay._({
    required this.summary,
    required this.unmaterialized,
    required this.overdueOutstanding,
  });

  final DailyTaskSummary summary;
  final int unmaterialized;
  final int overdueOutstanding;
  int get outstanding => summary.scheduled - summary.completed;
}

final class PlannerDayCoverageExceeded implements Exception {
  const PlannerDayCoverageExceeded();

  @override
  String toString() => 'Planner day cannot be summarized within the read limit';
}

extension PlannerDueDayRead on PlannerScheduleStore {
  /// Read one complete, bounded calendar day. The occurrence row is optional
  /// for a valid recurrence; missing rows are pending, not missing tasks.
  /// No occurrences are created during a dashboard read.
  Future<PlannerDueDay> readDueDay(
    PrivateAccessLease lease,
    LocalDay day,
  ) async {
    lease.requireActive();
    const maxTasks = 500;
    const maxScheduleBytes = 16 * 1024;
    final date = day.iso8601;
    final occurrenceKey = plannerOccurrenceKey(day);
    final now = _clock().toLocal();
    final today = LocalDay(now.year, now.month, now.day);
    try {
      final result = await _db.transaction(() async {
        lease.requireActive();
        final rows = await _db
            .customSelect(
              '''
SELECT t.id AS task_id, s.id, s.revision, s.effective_local_date,
       CASE WHEN length(s.encrypted_payload) <= ? THEN s.encrypted_payload END
         AS encrypted_payload,
       o.id AS occurrence_id, o.occurrence_key, o.local_date
FROM tasks t
LEFT JOIN task_schedule_revisions s ON s.task_id = t.id AND s.id = (
  SELECT newer.id FROM task_schedule_revisions newer
  WHERE newer.task_id = t.id AND newer.effective_local_date <= ?
  ORDER BY newer.revision DESC LIMIT 1
)
LEFT JOIN task_occurrences o ON o.task_id = t.id
  AND (o.local_date = ? OR o.occurrence_key = ?)
ORDER BY t.id
LIMIT ?
''',
              variables: [
                Variable<int>(maxScheduleBytes),
                Variable<String>(date),
                Variable<String>(date),
                Variable<String>(occurrenceKey),
                Variable<int>(maxTasks + 1),
              ],
            )
            .get();
        lease.requireActive();
        if (rows.length > maxTasks) throw const PlannerDayCoverageExceeded();

        final seen = <RecordId>{};
        var scheduled = 0;
        var completed = 0;
        var unmaterialized = 0;
        for (final row in rows) {
          lease.requireActive();
          final taskId = RecordId(row.read<String>('task_id'));
          final revisionId = row.readNullable<String>('id');
          final occurrenceId = row.readNullable<String>('occurrence_id');
          if (!seen.add(taskId) ||
              (occurrenceId != null &&
                  (row.read<String>('occurrence_key') != occurrenceKey ||
                      row.read<String>('local_date') != date))) {
            throw const RedactedFailure(FailureCode.corruptData);
          }
          if (revisionId == null) {
            if (occurrenceId != null) {
              throw const RedactedFailure(FailureCode.corruptData);
            }
            continue;
          }
          if (row.readNullable<Uint8List>('encrypted_payload') == null) {
            throw const RedactedFailure(FailureCode.corruptData);
          }
          final rule = await _checkedRule(lease, taskId, row);
          lease.requireActive();
          if (!rule.includes(day)) {
            if (occurrenceId != null) {
              throw const RedactedFailure(FailureCode.corruptData);
            }
            continue;
          }
          scheduled++;
          if (occurrenceId == null) {
            unmaterialized++;
            continue;
          }
          final occurrence = await _existing(lease, taskId, day, occurrenceKey);
          lease.requireActive();
          if (occurrence == null ||
              occurrence.id.value != occurrenceId ||
              occurrence.revisionId.value != revisionId) {
            throw const RedactedFailure(FailureCode.corruptData);
          }
          if (occurrence.isCompleted) completed++;
        }
        lease.requireActive();
        return PlannerDueDay._(
          summary: DailyTaskSummary(
            day: day,
            scheduled: scheduled,
            completed: completed,
          ),
          unmaterialized: unmaterialized,
          overdueOutstanding: date.compareTo(today.iso8601) < 0
              ? scheduled - completed
              : 0,
        );
      });
      lease.requireActive();
      return result;
    } on RedactedFailure {
      rethrow;
    } on PlannerDayCoverageExceeded {
      rethrow;
    } on FormatException {
      throw const RedactedFailure(FailureCode.corruptData);
    } catch (_) {
      throw const RedactedFailure(FailureCode.ioFailure);
    }
  }
}

/// Bind a repository to an authenticated lease. UI wiring must cancel streams
/// and clear displayed counts on lock. Date rollover is owned by the caller.
final class PlannerDueDayRepository implements PlannerSummaryRepository {
  const PlannerDueDayRepository(this._planner, this._lease);

  final PlannerScheduleStore _planner;
  final PrivateAccessLease _lease;

  @override
  Stream<DailyTaskSummary> watchDay(LocalDay day) async* {
    _lease.requireActive();
    final db = _planner._db;
    final changes = db
        .customSelect(
          'SELECT 1 AS ready',
          readsFrom: {db.tasks, db.taskScheduleRevisions, db.taskOccurrences},
        )
        .watch();
    await for (final _ in changes) {
      final result = await _planner.readDueDay(_lease, day);
      _lease.requireActive();
      yield result.summary;
    }
  }
}
