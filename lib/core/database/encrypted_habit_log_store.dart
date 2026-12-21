import 'dart:convert';

import 'package:drift/drift.dart';

import '../domain/habit_progress.dart';
import '../domain/repositories.dart';
import '../errors/redacted_failure.dart';
import '../security/life_os_crypto_channel.dart';
import '../security/record_envelope.dart';
import '../security/record_identity.dart';
import 'app_database.dart';
import 'encrypted_title_store.dart';

/// Decodes the plaintext of an authenticated, versioned schedule revision.
/// Implementations must verify that payload identity and revision metadata
/// match the supplied row identity; reject unsupported or mismatched versions.
/// Return null for unscheduled or paused days. No decoder is provided to the
/// app until the schedule format and authorization flow are integrated.
typedef DecodeHabitRule = HabitDayRule? Function({
  required Uint8List plaintext,
  required RecordId habitId,
  required RecordId scheduleId,
  required int revision,
  required String effectiveDay,
  required LocalDay day,
});

final class HabitLogSnapshot {
  const HabitLogSnapshot({
    required this.id,
    required this.habitId,
    required this.scheduleId,
    required this.day,
    required this.observedUnits,
  });

  final RecordId id;
  final RecordId habitId;
  final RecordId scheduleId;
  final LocalDay day;
  final int observedUnits;
}

final class HabitLogConflict implements Exception {
  const HabitLogConflict();

  @override
  String toString() => 'LifeOS habit already has a different log for this day';
}

/// Source-only adapter: not exposed through routes or providers.
/// One create-only observation per habit/day. Retrying the same generated
/// record ID and observation is safe; corrections require a separate command.
final class EncryptedHabitLogStore {
  EncryptedHabitLogStore({
    required this._database,
    required this._crypto,
    required this._decodeRule,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final LifeOsDatabase _database;
  final RecordCrypto _crypto;
  final DecodeHabitRule _decodeRule;
  final DateTime Function() _clock;

  Future<HabitLogSnapshot?> read(
    PrivateAccessLease lease, {
    required RecordId habitId,
    required LocalDay day,
  }) async {
    lease.requireActive();
    final snapshot = await _guard(() => _read(lease, habitId, day));
    lease.requireActive();
    return snapshot;
  }

  Future<HabitLogSnapshot> create(
    PrivateAccessLease lease, {
    required RecordId id,
    required RecordId habitId,
    required LocalDay day,
    required int observedUnits,
  }) async {
    lease.requireActive();
    final identity = _identity('habit_logs', id);
    final now = _clock().toLocal();
    if (observedUnits < 0 ||
        day.iso8601.compareTo(LocalDay(now.year, now.month, now.day).iso8601) >
            0) {
      throw const RedactedFailure(FailureCode.invalidInput);
    }

    final saved = await _guard(
      () => _database.transaction(() async {
        lease.requireActive();
        final current = await _read(lease, habitId, day);
        lease.requireActive();
        if (current != null) {
          if (current.id == id && current.observedUnits == observedUnits) {
            return current;
          }
          throw const HabitLogConflict();
        }
        // Apply the new-write bound after the exact legacy replay check.
        if (observedUnits > maxHabitObservedUnits) {
          throw const RedactedFailure(FailureCode.invalidInput);
        }

        final row = await _database
            .customSelect(
              'SELECT id, revision, effective_local_date, encrypted_payload '
              'FROM habit_schedule_revisions WHERE habit_id = ? '
              'AND effective_local_date <= ? '
              'ORDER BY effective_local_date DESC, revision DESC LIMIT 1',
              variables: [
                Variable<String>(habitId.value),
                Variable<String>(day.iso8601),
              ],
            )
            .getSingleOrNull();
        lease.requireActive();
        if (row == null) {
          throw const RedactedFailure(FailureCode.invalidInput);
        }

        final scheduleId = RecordId(row.read<String>('id'));
        await _requireScheduled(
          lease,
          row,
          habitId,
          scheduleId,
          day,
          observedUnits,
          failure: FailureCode.invalidInput,
        );
        final snapshot = HabitLogSnapshot(
          id: id,
          habitId: habitId,
          scheduleId: scheduleId,
          day: day,
          observedUnits: observedUnits,
        );
        final ciphertext = await _encode(identity, snapshot);
        lease.requireActive();
        final stamp = now.millisecondsSinceEpoch;
        final count = await _database.customUpdate(
          'INSERT INTO habit_logs '
          '(id, habit_id, schedule_revision_id, local_date, encrypted_payload, '
          'created_at_ms, updated_at_ms) VALUES (?, ?, ?, ?, ?, ?, ?) '
          'ON CONFLICT DO NOTHING',
          variables: [
            Variable<String>(id.value),
            Variable<String>(habitId.value),
            Variable<String>(scheduleId.value),
            Variable<String>(day.iso8601),
            Variable<Uint8List>(ciphertext),
            Variable<int>(stamp),
            Variable<int>(stamp),
          ],
          updates: {_database.habitLogs},
          updateKind: UpdateKind.insert,
        );
        lease.requireActive();
        if (count != 1) throw const HabitLogConflict();
        return snapshot;
      }),
    );
    lease.requireActive();
    return saved;
  }

  Future<HabitLogSnapshot?> _read(
    PrivateAccessLease lease,
    RecordId habitId,
    LocalDay day,
  ) async {
    final row = await _database
        .customSelect(
          'SELECT l.id, l.schedule_revision_id, l.encrypted_payload AS log_cipher, '
          's.revision, s.effective_local_date, s.encrypted_payload '
          'FROM habit_logs l LEFT JOIN habit_schedule_revisions s '
          'ON s.habit_id = l.habit_id AND s.id = l.schedule_revision_id '
          'WHERE l.habit_id = ? AND l.local_date = ?',
          variables: [
            Variable<String>(habitId.value),
            Variable<String>(day.iso8601),
          ],
        )
        .getSingleOrNull();
    lease.requireActive();
    if (row == null) return null;
    if (row.readNullable<int>('revision') == null) {
      throw const RedactedFailure(FailureCode.corruptData);
    }

    final id = RecordId(row.read<String>('id'));
    final scheduleId = RecordId(row.read<String>('schedule_revision_id'));
    final plaintext = await _open(
      _identity('habit_logs', id),
      row.read<Uint8List>('log_cipher'),
    );
    late final int units;
    try {
      lease.requireActive();
      units = _decode(plaintext, habitId, scheduleId, day);
    } finally {
      plaintext.fillRange(0, plaintext.length, 0);
    }
    // Interpret the log against its authenticated original revision, not
    // whichever revision is effective today.
    await _requireScheduled(
      lease,
      row,
      habitId,
      scheduleId,
      day,
      units,
      failure: FailureCode.corruptData,
    );
    lease.requireActive();
    return HabitLogSnapshot(
      id: id,
      habitId: habitId,
      scheduleId: scheduleId,
      day: day,
      observedUnits: units,
    );
  }

  Future<void> _requireScheduled(
    PrivateAccessLease lease,
    QueryRow row,
    RecordId habitId,
    RecordId scheduleId,
    LocalDay day,
    int units, {
    required FailureCode failure,
  }) async {
    lease.requireActive();
    final effectiveDay = row.read<String>('effective_local_date');
    final revision = row.read<int>('revision');
    if (effectiveDay.compareTo(day.iso8601) > 0 || revision <= 0) {
      throw const RedactedFailure(FailureCode.corruptData);
    }
    final plaintext = await _open(
      _identity('habit_schedule_revisions', scheduleId),
      row.read<Uint8List>('encrypted_payload'),
    );
    try {
      lease.requireActive();
      final HabitDayRule? rule;
      try {
        rule = _decodeRule(
          plaintext: plaintext,
          habitId: habitId,
          scheduleId: scheduleId,
          revision: revision,
          effectiveDay: effectiveDay,
          day: day,
        );
      } on RedactedFailure {
        rethrow;
      } catch (_) {
        throw const RedactedFailure(FailureCode.corruptData);
      }
      if (rule == null || rule.rest) throw RedactedFailure(failure);
      try {
        // Validate binary/numeric units. Being below or above the target can
        // be a valid recorded observation and is not a storage error.
        rule.target.metBy(units);
      } on FormatException {
        throw RedactedFailure(failure);
      }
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

  Future<Uint8List> _open(RecordIdentity identity, Uint8List ciphertext) async {
    RecordEnvelope.validate(ciphertext);
    final result = await _crypto.open(identity, ciphertext);
    if (result.length != ciphertext.length - RecordEnvelope.overheadBytes) {
      result.fillRange(0, result.length, 0);
      throw const RedactedFailure(FailureCode.securityUnavailable);
    }
    return result;
  }

  Future<Uint8List> _encode(
    RecordIdentity identity,
    HabitLogSnapshot snapshot,
  ) async {
    final plaintext = Uint8List.fromList(
      utf8.encode(
        jsonEncode({
          'version': 1,
          'habit': snapshot.habitId.value,
          'schedule': snapshot.scheduleId.value,
          'day': snapshot.day.iso8601,
          'units': snapshot.observedUnits,
        }),
      ),
    );
    try {
      final result = await _crypto.seal(identity, plaintext);
      RecordEnvelope.validate(result);
      if (result.length != plaintext.length + RecordEnvelope.overheadBytes) {
        throw const RedactedFailure(FailureCode.securityUnavailable);
      }
      return result;
    } finally {
      plaintext.fillRange(0, plaintext.length, 0);
    }
  }

  static int _decode(
    Uint8List plaintext,
    RecordId habitId,
    RecordId scheduleId,
    LocalDay day,
  ) {
    try {
      final map = jsonDecode(utf8.decode(plaintext));
      if (map is! Map<String, dynamic> ||
          map.length != 5 ||
          map['version'] is! int ||
          map['version'] != 1 ||
          map['habit'] != habitId.value ||
          map['schedule'] != scheduleId.value ||
          map['day'] != day.iso8601 ||
          map['units'] is! int ||
          (map['units'] as int) < 0) {
        throw const FormatException();
      }
      return map['units'] as int;
    } catch (_) {
      throw const RedactedFailure(FailureCode.corruptData);
    }
  }

  static Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on RedactedFailure {
      rethrow;
    } on HabitLogConflict {
      rethrow;
    } catch (_) {
      throw const RedactedFailure(FailureCode.ioFailure);
    }
  }
}
