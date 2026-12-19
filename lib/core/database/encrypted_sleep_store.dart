import 'dart:convert';
import 'dart:typed_data';

import 'package:drift/drift.dart';

import '../domain/recorded_sleep_duration.dart';
import '../domain/repositories.dart';
import '../errors/redacted_failure.dart';
import '../security/life_os_crypto_channel.dart';
import '../security/record_envelope.dart';
import '../security/record_identity.dart';
import 'app_database.dart';
import 'encrypted_title_store.dart';

final class SleepStorageConflict implements Exception {
  const SleepStorageConflict();

  @override
  String toString() => 'Conflicting recorded sleep data';
}

/// Private source adapter only. Date and zone metadata remain encrypted;
/// without a plaintext index reads scan a capped, consistent snapshot, or
/// refuse coverage instead of returning an incomplete or synthetic total.
final class EncryptedSleepStore {
  EncryptedSleepStore({
    required LifeOsDatabase database,
    required RecordCrypto crypto,
    DateTime Function()? clock,
  }) : _db = database,
       _crypto = crypto,
       _clock = clock ?? DateTime.now;

  static const _maxSessions = 2000;
  static const _maxEnvelopeBytes = 2048;
  final LifeOsDatabase _db;
  final RecordCrypto _crypto;
  final DateTime Function() _clock;

  Future<SleepDayTotal> readDay(PrivateAccessLease lease, LocalDay day) =>
      _guard(
        lease,
        () => _db.transaction(() async {
          final sessions = await _snapshot(lease);
          lease.requireActive();
          return summarizeRecordedSleepDay(day, sessions);
        }),
      );

  /// Verify one opaque record ID without scanning the encrypted history.
  /// An authenticated record's presence does not establish payload equality
  /// with a draft that the caller has already discarded.
  Future<bool> containsRecordedSession(PrivateAccessLease lease, RecordId id) =>
      _guard(lease, () async {
        final identity = _identity(id);
        final row = await _db
            .customSelect(
              'SELECT CASE WHEN length(encrypted_payload) <= ? '
              'THEN encrypted_payload END AS envelope '
              'FROM sleep_logs WHERE id = ?',
              variables: [
                Variable<int>(_maxEnvelopeBytes),
                Variable<String>(id.value),
              ],
            )
            .getSingleOrNull();
        lease.requireActive();
        if (row == null) return false;
        await _verifiedSession(lease, id, identity, row);
        return true;
      });

  /// Append one explicit interval. Retrying the same ID and exact authored
  /// payload is a no-op; a conflicting ID or distinct overlap is refused.
  /// Existing records are never overwritten, including on a failed retry.
  Future<RecordedSleepSession> create(
    PrivateAccessLease lease,
    RecordedSleepSession session,
  ) => _guard(
    lease,
    () => _db.transaction(() async {
      final sessions = await _snapshot(lease);
      lease.requireActive();
      for (final previous in sessions) {
        if (previous.id == session.id) {
          if (!_samePayload(previous, session)) {
            throw const SleepStorageConflict();
          }
          return previous;
        }
      }
      if (sessions.length >= _maxSessions) {
        throw const SleepDayCoverageExceeded();
      }
      for (final previous in sessions) {
        if (session.startedUtc.isBefore(previous.endedUtc) &&
            previous.startedUtc.isBefore(session.endedUtc)) {
          throw const SleepStorageConflict();
        }
      }
      final identity = _identity(session.id);
      final clear = Uint8List.fromList(utf8.encode(jsonEncode(_body(session))));
      try {
        final sealed = await _crypto.seal(identity, clear);
        lease.requireActive();
        RecordEnvelope.validate(sealed);
        if (sealed.length > _maxEnvelopeBytes ||
            sealed.length != clear.length + RecordEnvelope.overheadBytes) {
          throw const RedactedFailure(FailureCode.securityUnavailable);
        }
        final stamp = _clock().millisecondsSinceEpoch;
        final count = await _db.customUpdate(
          'INSERT INTO sleep_logs '
          '(id, encrypted_payload, created_at_ms, updated_at_ms) '
          'VALUES (?, ?, ?, ?) ON CONFLICT(id) DO NOTHING',
          variables: [
            Variable<String>(session.id.value),
            Variable<Uint8List>(sealed),
            Variable<int>(stamp),
            Variable<int>(stamp),
          ],
          updates: {_db.sleepLogs},
          updateKind: UpdateKind.insert,
        );
        lease.requireActive();
        if (count != 1) throw const SleepStorageConflict();
        return session;
      } finally {
        clear.fillRange(0, clear.length, 0);
      }
    }),
  );

  Future<List<RecordedSleepSession>> _snapshot(PrivateAccessLease lease) async {
    lease.requireActive();
    final rows = await _db
        .customSelect(
          'SELECT id, CASE WHEN length(encrypted_payload) <= ? '
          'THEN encrypted_payload END AS envelope '
          'FROM sleep_logs ORDER BY id LIMIT ?',
          variables: [
            Variable<int>(_maxEnvelopeBytes),
            Variable<int>(_maxSessions + 1),
          ],
        )
        .get();
    lease.requireActive();
    if (rows.length > _maxSessions) throw const SleepDayCoverageExceeded();
    final result = <RecordedSleepSession>[];
    for (final row in rows) {
      lease.requireActive();
      final id = RecordId(row.read<String>('id'));
      result.add(await _verifiedSession(lease, id, _identity(id), row));
    }
    result.sort((a, b) => a.startedUtc.compareTo(b.startedUtc));
    for (var i = 1; i < result.length; i++) {
      if (result[i].startedUtc.isBefore(result[i - 1].endedUtc)) {
        throw const RedactedFailure(FailureCode.corruptData);
      }
    }
    lease.requireActive();
    return result;
  }

  Future<RecordedSleepSession> _verifiedSession(
    PrivateAccessLease lease,
    RecordId id,
    RecordIdentity identity,
    QueryRow row,
  ) async {
    lease.requireActive();
    final envelope = row.readNullable<Uint8List>('envelope');
    if (envelope == null) {
      throw const RedactedFailure(FailureCode.corruptData);
    }
    RecordEnvelope.validate(envelope);
    final clear = await _crypto.open(identity, envelope);
    try {
      lease.requireActive();
      if (clear.length != envelope.length - RecordEnvelope.overheadBytes) {
        throw const RedactedFailure(FailureCode.securityUnavailable);
      }
      return _decode(id, clear);
    } finally {
      clear.fillRange(0, clear.length, 0);
    }
  }

  static Map<String, Object> _body(RecordedSleepSession session) => {
    'v': 1,
    'id': session.id.value,
    'start': session.startedUtc.microsecondsSinceEpoch,
    'end': session.endedUtc.microsecondsSinceEpoch,
    'startZone': session.startZone.zoneId,
    'startOffset': session.startZone.offsetSeconds,
    'endZone': session.endZone.zoneId,
    'endOffset': session.endZone.offsetSeconds,
    'kind': session.kind.name,
  };

  static bool _samePayload(
    RecordedSleepSession first,
    RecordedSleepSession second,
  ) {
    final left = _body(first);
    final right = _body(second);
    return left.entries.every((entry) => right[entry.key] == entry.value);
  }

  static RecordedSleepSession _decode(RecordId id, Uint8List clear) {
    final decoded = jsonDecode(utf8.decode(clear));
    if (decoded is! Map<String, dynamic> ||
        decoded.length != 9 ||
        decoded['v'] is! int ||
        decoded['v'] != 1 ||
        decoded['id'] != id.value ||
        decoded['start'] is! int ||
        decoded['end'] is! int ||
        decoded['startZone'] is! String ||
        decoded['endZone'] is! String ||
        decoded['startOffset'] is! int ||
        decoded['endOffset'] is! int ||
        decoded['kind'] is! String) {
      throw const FormatException('Invalid recorded sleep payload');
    }
    return RecordedSleepSession(
      id: id,
      startedUtc: DateTime.fromMicrosecondsSinceEpoch(
        decoded['start'] as int,
        isUtc: true,
      ),
      endedUtc: DateTime.fromMicrosecondsSinceEpoch(
        decoded['end'] as int,
        isUtc: true,
      ),
      startZone: RecordedSleepZone(
        zoneId: decoded['startZone'] as String,
        offsetSeconds: decoded['startOffset'] as int,
      ),
      endZone: RecordedSleepZone(
        zoneId: decoded['endZone'] as String,
        offsetSeconds: decoded['endOffset'] as int,
      ),
      kind: SleepSessionKind.values.byName(decoded['kind'] as String),
    );
  }

  static RecordIdentity _identity(RecordId id) => RecordIdentity(
    namespace: 'sleep_logs',
    recordId: id.value,
    field: 'encrypted_payload',
  );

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
    } on SleepDayCoverageExceeded {
      rethrow;
    } on SleepStorageConflict {
      rethrow;
    } on FormatException {
      throw const RedactedFailure(FailureCode.corruptData);
    } on ArgumentError {
      throw const RedactedFailure(FailureCode.corruptData);
    } catch (_) {
      throw const RedactedFailure(FailureCode.ioFailure);
    }
  }
}
