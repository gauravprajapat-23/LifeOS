import 'dart:typed_data';

import 'package:drift/drift.dart';

import '../domain/habit_progress.dart';
import '../domain/repositories.dart';
import '../errors/redacted_failure.dart';
import '../security/life_os_crypto_channel.dart';
import '../security/record_envelope.dart';
import '../security/record_identity.dart';
import 'app_database.dart';
import 'committed_day_summaries.dart';
import 'encrypted_habit_log_store.dart';
import 'encrypted_title_store.dart';
import 'habit_schedule_payload.dart';

/// Greater populations need another read strategy, not a truncated count.
final class HabitDayCoverageExceeded implements Exception {
  const HabitDayCoverageExceeded();

  @override
  String toString() => 'Habit day cannot be summarized within the read limit';
}

/// Authenticated read-only P06 source adapter. Bound to a single session lease;
/// consumers must dispose subscribers and clear displayed counts when it locks.
/// No provider registration or private route is enabled by this file.
final class EncryptedHabitDayReader implements HabitSummaryRepository {
  EncryptedHabitDayReader({
    required LifeOsDatabase database,
    required RecordCrypto crypto,
    required PrivateAccessLease lease,
    DateTime Function()? clock,
  }) : _db = database,
       _crypto = crypto,
       _lease = lease,
       _clock = clock ?? DateTime.now,
       _logs = EncryptedHabitLogStore(
         database: database,
         crypto: crypto,
         decodeRule: HabitSchedulePayload.decodeRule,
       );

  static const _maxHabits = 500;
  // V1 has at most 366 rest dates; this limit leaves ample envelope overhead
  // without fetching arbitrarily large malformed BLOBs for the entire day.
  static const _maxScheduleBytes = 16 * 1024;
  final LifeOsDatabase _db;
  final RecordCrypto _crypto;
  final PrivateAccessLease _lease;
  final DateTime Function() _clock;
  final EncryptedHabitLogStore _logs;

  @override
  Stream<DailyHabitSummary> watchDay(LocalDay day) async* {
    _lease.requireActive();
    // Listen only for committed updates, then resolve a fresh, consistent
    // snapshot rather than aggregating stale rows from the notification.
    final changes = _db
        .customSelect(
          'SELECT 1 AS ready',
          readsFrom: {_db.habits, _db.habitLogs, _db.habitScheduleRevisions},
        )
        .watch();
    await for (final _ in changes) {
      _lease.requireActive();
      final summary = await readDay(day);
      _lease.requireActive();
      yield summary;
    }
  }

  Future<DailyHabitSummary> readDay(LocalDay day) async {
    _lease.requireActive();
    final now = _clock().toLocal();
    final today = LocalDay(now.year, now.month, now.day);
    if (day.iso8601.compareTo(today.iso8601) > 0) {
      throw const RedactedFailure(FailureCode.invalidInput);
    }
    try {
      final summary = await _db.transaction(() async {
        _lease.requireActive();
        // Use the immutable log revision when observed; otherwise use the
        // revision effective on the requested day. A missing original revision
        // is a hard failure, not a fallback to the current schedule.
        final rows = await _db
            .customSelect(
              '''
SELECT h.id AS habit_id, l.id AS log_id, s.id AS schedule_id,
       s.revision, s.effective_local_date,
       CASE WHEN length(s.encrypted_payload) <= ? THEN s.encrypted_payload END
         AS encrypted_payload
FROM habits h
LEFT JOIN habit_logs l ON l.habit_id = h.id AND l.local_date = ?
LEFT JOIN habit_schedule_revisions s ON s.habit_id = h.id AND s.id =
  CASE WHEN l.id IS NOT NULL THEN l.schedule_revision_id ELSE (
    SELECT newer.id
    FROM habit_schedule_revisions newer
    WHERE newer.habit_id = h.id AND newer.effective_local_date <= ?
    ORDER BY newer.effective_local_date DESC, newer.revision DESC
    LIMIT 1
  ) END
ORDER BY h.id
LIMIT ?
''',
              variables: [
                Variable<int>(_maxScheduleBytes),
                Variable<String>(day.iso8601),
                Variable<String>(day.iso8601),
                Variable<int>(_maxHabits + 1),
              ],
            )
            .get();
        _lease.requireActive();
        if (rows.length > _maxHabits) {
          throw const HabitDayCoverageExceeded();
        }

        final contributions = <CommittedHabitDay>[];
        for (final row in rows) {
          _lease.requireActive();
          final habitId = RecordId(row.read<String>('habit_id'));
          final scheduleId = row.readNullable<String>('schedule_id');
          final logId = row.readNullable<String>('log_id');
          HabitDayRule? rule;
          int? observedUnits;
          if (scheduleId == null) {
            if (logId != null) {
              throw const RedactedFailure(FailureCode.corruptData);
            }
          } else {
            final revisionId = RecordId(scheduleId);
            rule = await _readRule(row, habitId, revisionId, day);
            if (logId != null) {
              final log = await _logs.read(_lease, habitId: habitId, day: day);
              _lease.requireActive();
              if (log == null ||
                  log.id.value != logId ||
                  log.scheduleId != revisionId) {
                throw const RedactedFailure(FailureCode.corruptData);
              }
              observedUnits = log.observedUnits;
            }
          }
          contributions.add(
            CommittedHabitDay.fromRule(
              habitId: habitId,
              day: day,
              today: today,
              rule: rule,
              observedUnits: observedUnits,
            ),
          );
        }
        _lease.requireActive();
        return projectCommittedHabitDay(day, contributions);
      });
      _lease.requireActive();
      return summary;
    } on RedactedFailure {
      rethrow;
    } on HabitDayCoverageExceeded {
      rethrow;
    } on FormatException {
      throw const RedactedFailure(FailureCode.corruptData);
    } catch (_) {
      throw const RedactedFailure(FailureCode.ioFailure);
    }
  }

  Future<HabitDayRule?> _readRule(
    QueryRow row,
    RecordId habitId,
    RecordId revisionId,
    LocalDay day,
  ) async {
    _lease.requireActive();
    final envelope = row.readNullable<Uint8List>('encrypted_payload');
    if (envelope == null) {
      throw const RedactedFailure(FailureCode.corruptData);
    }
    RecordEnvelope.validate(envelope);
    final plaintext = await _crypto.open(
      RecordIdentity(
        namespace: 'habit_schedule_revisions',
        recordId: revisionId.value,
        field: 'encrypted_payload',
      ),
      envelope,
    );
    try {
      _lease.requireActive();
      if (plaintext.length != envelope.length - RecordEnvelope.overheadBytes) {
        throw const RedactedFailure(FailureCode.securityUnavailable);
      }
      return HabitSchedulePayload.decodeRule(
        plaintext: plaintext,
        habitId: habitId,
        scheduleId: revisionId,
        revision: row.read<int>('revision'),
        effectiveDay: row.read<String>('effective_local_date'),
        day: day,
      );
    } finally {
      plaintext.fillRange(0, plaintext.length, 0);
    }
  }
}
