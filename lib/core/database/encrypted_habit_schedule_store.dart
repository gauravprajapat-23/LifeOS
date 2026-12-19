import 'dart:typed_data';

import 'package:drift/drift.dart';

import '../domain/habit_progress.dart';
import '../domain/repositories.dart';
import '../domain/scheduled_days.dart';
import '../errors/redacted_failure.dart';
import '../security/life_os_crypto_channel.dart';
import '../security/record_envelope.dart';
import '../security/record_identity.dart';
import 'app_database.dart';
import 'encrypted_title_store.dart';
import 'habit_schedule_payload.dart';

final class HabitScheduleConflict implements Exception {
  const HabitScheduleConflict();

  @override
  String toString() => 'LifeOS habit schedule changed or overlaps history';
}

final class HabitScheduleHead {
  const HabitScheduleHead(this.id, this.revision, this.effective);

  final RecordId id;
  final int revision;
  final LocalDay effective;
}

/// Append-only encrypted schedule persistence. Not registered in the app.
/// Revisions may start today or later, never at or before an existing
/// revision's start. A revision cannot supersede a day already logged.
final class EncryptedHabitScheduleStore {
  EncryptedHabitScheduleStore({
    required LifeOsDatabase database,
    required RecordCrypto crypto,
    DateTime Function()? clock,
  }) : _db = database,
       _crypto = crypto,
       _clock = clock ?? DateTime.now;

  final LifeOsDatabase _db;
  final RecordCrypto _crypto;
  final DateTime Function() _clock;

  Future<HabitScheduleHead?> readHead(
    PrivateAccessLease lease, {
    required RecordId habitId,
  }) => _guard(lease, () async {
    _identity('habits', habitId);
    return _readHead(lease, habitId);
  });

  Future<HabitScheduleHead> append(
    PrivateAccessLease lease, {
    required RecordId habitId,
    required RecordId revisionId,
    required int expectedPrevious,
    required LocalDay effective,
    required ScheduledDays schedule,
    required HabitTarget target,
    required Set<LocalDay> restDays,
    required bool paused,
  }) => _guard(lease, () async {
    _identity('habits', habitId);
    final identity = _identity('habit_schedule_revisions', revisionId);
    final revision = expectedPrevious + 1;
    if (expectedPrevious < 0 ||
        expectedPrevious >= 1000000000 ||
        (!paused &&
            schedule.end != null &&
            schedule.end!.iso8601.compareTo(effective.iso8601) < 0)) {
      throw const RedactedFailure(FailureCode.invalidInput);
    }

    final plaintext = HabitSchedulePayload.encode(
      habitId: habitId,
      scheduleId: revisionId,
      revision: revision,
      effective: effective,
      schedule: schedule,
      target: target,
      restDays: restDays,
      paused: paused,
    );
    final Uint8List envelope;
    try {
      envelope = await _crypto.seal(identity, plaintext);
      lease.requireActive();
      RecordEnvelope.validate(envelope);
      if (envelope.length != plaintext.length + RecordEnvelope.overheadBytes) {
        throw const RedactedFailure(FailureCode.securityUnavailable);
      }
    } finally {
      plaintext.fillRange(0, plaintext.length, 0);
    }

    return _db.transaction(() async {
      lease.requireActive();
      final now = _clock().toLocal();
      final today = LocalDay(now.year, now.month, now.day);
      if (effective.iso8601.compareTo(today.iso8601) < 0) {
        throw const HabitScheduleConflict();
      }
      final parent = await _db
          .customSelect(
            'SELECT 1 AS found FROM habits WHERE id = ?',
            variables: [Variable<String>(habitId.value)],
          )
          .getSingleOrNull();
      lease.requireActive();
      if (parent == null) {
        throw const RedactedFailure(FailureCode.invalidInput);
      }
      final current = await _readHead(lease, habitId);
      if ((current?.revision ?? 0) != expectedPrevious ||
          (current != null &&
              current.effective.iso8601.compareTo(effective.iso8601) >= 0)) {
        throw const HabitScheduleConflict();
      }
      final logOverlap = await _db
          .customSelect(
            'SELECT 1 AS found FROM habit_logs '
            'WHERE habit_id = ? AND local_date >= ? LIMIT 1',
            variables: [
              Variable<String>(habitId.value),
              Variable<String>(effective.iso8601),
            ],
          )
          .getSingleOrNull();
      lease.requireActive();
      if (logOverlap != null) throw const HabitScheduleConflict();

      final stamp = now.millisecondsSinceEpoch;
      final count = await _db.customUpdate(
        'INSERT INTO habit_schedule_revisions '
        '(id, habit_id, revision, effective_local_date, encrypted_payload, '
        'created_at_ms, updated_at_ms) VALUES (?, ?, ?, ?, ?, ?, ?) '
        'ON CONFLICT DO NOTHING',
        variables: [
          Variable<String>(revisionId.value),
          Variable<String>(habitId.value),
          Variable<int>(revision),
          Variable<String>(effective.iso8601),
          Variable<Uint8List>(envelope),
          Variable<int>(stamp),
          Variable<int>(stamp),
        ],
        updates: {_db.habitScheduleRevisions},
        updateKind: UpdateKind.insert,
      );
      lease.requireActive();
      if (count != 1) throw const HabitScheduleConflict();
      return HabitScheduleHead(revisionId, revision, effective);
    });
  });

  Future<HabitScheduleHead?> _readHead(
    PrivateAccessLease lease,
    RecordId habitId,
  ) async {
    lease.requireActive();
    final row = await _db
        .customSelect(
          'SELECT id, revision, effective_local_date, encrypted_payload '
          'FROM habit_schedule_revisions WHERE habit_id = ? '
          'ORDER BY revision DESC LIMIT 1',
          variables: [Variable<String>(habitId.value)],
        )
        .getSingleOrNull();
    lease.requireActive();
    if (row == null) return null;
    final id = RecordId(row.read<String>('id'));
    final revision = row.read<int>('revision');
    final effective = _parseDay(row.read<String>('effective_local_date'));
    final envelope = row.read<Uint8List>('encrypted_payload');
    RecordEnvelope.validate(envelope);
    final plaintext = await _crypto.open(
      _identity('habit_schedule_revisions', id),
      envelope,
    );
    try {
      lease.requireActive();
      if (plaintext.length != envelope.length - RecordEnvelope.overheadBytes) {
        throw const RedactedFailure(FailureCode.securityUnavailable);
      }
      // Even a paused or unscheduled effective day authenticates the full
      // schedule before the codec returns null.
      HabitSchedulePayload.decodeRule(
        plaintext: plaintext,
        habitId: habitId,
        scheduleId: id,
        revision: revision,
        effectiveDay: effective.iso8601,
        day: effective,
      );
      return HabitScheduleHead(id, revision, effective);
    } finally {
      plaintext.fillRange(0, plaintext.length, 0);
    }
  }

  static RecordIdentity _identity(String namespace, RecordId id) =>
      RecordIdentity(
        namespace: namespace,
        recordId: id.value,
        field: 'encrypted_payload',
      );

  static LocalDay _parseDay(String value) {
    try {
      final parts = value.split('-');
      if (parts.length != 3) throw const FormatException();
      final day = LocalDay(
        int.parse(parts[0]),
        int.parse(parts[1]),
        int.parse(parts[2]),
      );
      if (day.iso8601 != value) throw const FormatException();
      return day;
    } catch (_) {
      throw const RedactedFailure(FailureCode.corruptData);
    }
  }

  static Future<T> _guard<T>(
    PrivateAccessLease lease,
    Future<T> Function() action,
  ) async {
    lease.requireActive();
    try {
      final result = await action();
      lease.requireActive();
      return result;
    } on RedactedFailure {
      rethrow;
    } on HabitScheduleConflict {
      rethrow;
    } catch (_) {
      throw const RedactedFailure(FailureCode.ioFailure);
    }
  }
}
