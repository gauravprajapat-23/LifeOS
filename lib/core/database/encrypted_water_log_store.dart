import 'dart:convert';
import 'dart:typed_data';

import 'package:drift/drift.dart';

import '../domain/repositories.dart';
import '../domain/scheduled_days.dart';
import '../domain/water_tracking.dart';
import '../errors/redacted_failure.dart';
import '../security/life_os_crypto_channel.dart';
import '../security/record_envelope.dart';
import '../security/record_identity.dart';
import 'app_database.dart';
import 'encrypted_title_store.dart';

final class WaterLogConflict implements Exception {
  const WaterLogConflict();

  @override
  String toString() => 'LifeOS water entry ID belongs to different data';
}

/// No plaintext day index exists, so a whole-window calculation must
/// authenticate all candidate rows. Never return partial consumption totals.
final class WaterHistoryCapacityExceeded implements Exception {
  const WaterHistoryCapacityExceeded();

  @override
  String toString() => 'LifeOS water history exceeds the supported scan limit';
}

final class WaterLogPage {
  WaterLogPage._(List<WaterLogEntry> entries, this.nextAfter)
    : entries = List.unmodifiable(entries);

  final List<WaterLogEntry> entries;

  /// Opaque record-ID cursor, not a day number or chronological offset.
  final RecordId? nextAfter;
}

/// Inactive adapter for existing water_logs. Amount and historical local
/// day are only inside the authenticated envelope. The table has no
/// unencrypted daily index; pagination is by opaque ID instead.
final class EncryptedWaterLogStore {
  EncryptedWaterLogStore({
    required LifeOsDatabase database,
    required RecordCrypto crypto,
    DateTime Function()? clock,
  }) : _db = database,
       _crypto = crypto,
       _clock = clock ?? DateTime.now;

  // Keep malformed or oversized legacy rows out of the Dart/Drift
  // transport entirely. This v1 record has only an ID, a day and an amount.
  static const _maxEnvelopeBytes = 2048;
  static const _maxHistoryRows = 500;
  static const _boundedCipher =
      "CASE WHEN typeof(encrypted_payload) = 'blob' "
      'AND length(encrypted_payload) <= $_maxEnvelopeBytes '
      'THEN encrypted_payload ELSE NULL END AS encrypted_payload';

  final LifeOsDatabase _db;
  final RecordCrypto _crypto;
  final DateTime Function() _clock;

  /// Retrying the same generated ID and identical input is a no-op even
  /// after process death. The caller must retain that ID across retries.
  /// Different IDs are different logs; no amount/time heuristics merge them.
  Future<WaterLogEntry> create(PrivateAccessLease lease, WaterLogEntry entry) =>
      _guarded(lease, () async {
        final identity = _identity(entry.id);
        return _db.transaction(() async {
          final current = await _find(lease, entry.id);
          if (current != null) return _match(entry, current);
          final encrypted = await _seal(lease, identity, entry);
          lease.requireActive();

          final createdAt = _clock().millisecondsSinceEpoch;
          if (createdAt < 1) {
            throw const RedactedFailure(FailureCode.invalidInput);
          }
          final rows = await _db.customUpdate(
            'INSERT INTO water_logs (id, encrypted_payload, created_at_ms, '
            'updated_at_ms) VALUES (?, ?, ?, ?) ON CONFLICT(id) DO NOTHING',
            variables: [
              Variable<String>(entry.id.value),
              Variable<Uint8List>(encrypted),
              Variable<int>(createdAt),
              Variable<int>(createdAt),
            ],
            updates: {_db.waterLogs},
            updateKind: UpdateKind.insert,
          );
          lease.requireActive();
          if (rows == 1) return entry;
          if (rows != 0) {
            throw const RedactedFailure(FailureCode.ioFailure);
          }
          final committed = await _find(lease, entry.id);
          if (committed == null) throw const WaterLogConflict();
          return _match(entry, committed);
        });
      });

  Future<WaterLogEntry?> read(PrivateAccessLease lease, RecordId id) =>
      _guarded(lease, () => _find(lease, id));

  /// Each returned row is authenticated before it leaves this adapter.
  /// Consumers may order or group by recordedDay after exhausting pages;
  /// this is not a date-filtered query or an across-page database snapshot.
  Future<WaterLogPage> readPage(
    PrivateAccessLease lease, {
    RecordId? after,
    int maximum = 50,
  }) => _guarded(lease, () async {
    if (maximum < 1 || maximum > 100) {
      throw const RedactedFailure(FailureCode.invalidInput);
    }
    if (after != null) _identity(after);
    final rows = await _db
        .customSelect(
          after == null
              ? 'SELECT id, $_boundedCipher FROM water_logs ORDER BY id LIMIT ?'
              : 'SELECT id, $_boundedCipher FROM water_logs '
                    'WHERE id > ? ORDER BY id LIMIT ?',
          variables: [
            if (after != null) Variable<String>(after.value),
            Variable<int>(maximum + 1),
          ],
        )
        .get();
    lease.requireActive();
    final entries = <WaterLogEntry>[];
    for (final row in rows.take(maximum)) {
      final id = RecordId(row.read<String>('id'));
      entries.add(await _open(lease, id, row));
    }
    return WaterLogPage._(
      entries,
      rows.length > maximum ? entries.last.id : null,
    );
  });

  /// Computes one truthful window from a single SQLite statement snapshot.
  /// Ciphertexts are capped in SQL before transfer. Without an indexed
  /// authorized day projection, every stored row is a potential match; fail
  /// explicitly above the scan ceiling rather than clipping historical totals.
  /// Goals are caller-supplied per persisted local day, never fabricated.
  Future<List<WaterDaySummary>> readHistory(
    PrivateAccessLease lease, {
    required DayRange window,
    required Map<LocalDay, WaterAmount> userGoals,
  }) => _guarded(lease, () async {
    final List<LocalDay> days;
    try {
      days = calendarDays(window).toList(growable: false);
    } on FormatException {
      throw const RedactedFailure(FailureCode.invalidInput);
    }
    final goals = <LocalDay, WaterAmount>{};
    for (final day in days) {
      final goal = userGoals[day];
      if (goal != null) goals[day] = goal;
    }
    final rows = await _db
        .customSelect(
          'SELECT id, $_boundedCipher FROM water_logs ORDER BY id LIMIT ?',
          variables: [Variable<int>(_maxHistoryRows + 1)],
        )
        .get();
    lease.requireActive();
    if (rows.length > _maxHistoryRows) {
      throw const WaterHistoryCapacityExceeded();
    }
    final entries = <WaterLogEntry>[];
    final first = window.start.iso8601;
    final last = window.end.iso8601;
    for (final row in rows) {
      final id = RecordId(row.read<String>('id'));
      final entry = await _open(lease, id, row);
      final day = entry.recordedDay.iso8601;
      if (day.compareTo(first) >= 0 && day.compareTo(last) <= 0) {
        entries.add(entry);
      }
    }
    lease.requireActive();
    return summarizeWaterHistory(
      window: window,
      entries: entries,
      userGoals: goals,
    );
  });

  Future<WaterLogEntry?> _find(PrivateAccessLease lease, RecordId id) async {
    _identity(id);
    lease.requireActive();
    final row = await _db
        .customSelect(
          'SELECT $_boundedCipher FROM water_logs WHERE id = ?',
          variables: [Variable<String>(id.value)],
        )
        .getSingleOrNull();
    lease.requireActive();
    if (row == null) return null;
    return _open(lease, id, row);
  }

  static WaterLogEntry _match(WaterLogEntry request, WaterLogEntry current) {
    if (request.id != current.id ||
        request.recordedDay != current.recordedDay ||
        request.amount.millilitres != current.amount.millilitres) {
      throw const WaterLogConflict();
    }
    return current;
  }

  Future<Uint8List> _seal(
    PrivateAccessLease lease,
    RecordIdentity identity,
    WaterLogEntry entry,
  ) async {
    final clear = Uint8List.fromList(
      utf8.encode(
        jsonEncode({
          'v': 1,
          'id': entry.id.value,
          'recordedDay': entry.recordedDay.iso8601,
          'millilitres': entry.amount.millilitres,
        }),
      ),
    );
    try {
      if (clear.length + RecordEnvelope.overheadBytes > _maxEnvelopeBytes) {
        throw const RedactedFailure(FailureCode.invalidInput);
      }
      lease.requireActive();
      final sealed = await _crypto.seal(identity, clear);
      lease.requireActive();
      RecordEnvelope.validate(sealed);
      if (sealed.length != clear.length + RecordEnvelope.overheadBytes) {
        throw const RedactedFailure(FailureCode.securityUnavailable);
      }
      return sealed;
    } finally {
      clear.fillRange(0, clear.length, 0);
    }
  }

  Future<WaterLogEntry> _open(
    PrivateAccessLease lease,
    RecordId id,
    QueryRow row,
  ) async {
    lease.requireActive();
    final envelope = row.readNullable<Uint8List>('encrypted_payload');
    if (envelope == null || envelope.length > _maxEnvelopeBytes) {
      throw const RedactedFailure(FailureCode.corruptData);
    }
    RecordEnvelope.validate(envelope);
    final clear = await _crypto.open(_identity(id), envelope);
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

  static WaterLogEntry _decode(RecordId id, Uint8List clear) {
    try {
      final data = jsonDecode(utf8.decode(clear));
      if (data is! Map<String, dynamic> ||
          data.length != 4 ||
          data['v'] is! int ||
          data['v'] != 1 ||
          data['id'] != id.value ||
          data['recordedDay'] is! String ||
          data['millilitres'] is! int) {
        throw const FormatException();
      }
      final date = data['recordedDay'] as String;
      final parts = date.split('-');
      if (date.length != 10 || parts.length != 3) {
        throw const FormatException();
      }
      final day = LocalDay(
        int.parse(parts[0]),
        int.parse(parts[1]),
        int.parse(parts[2]),
      );
      if (day.iso8601 != date) throw const FormatException();
      return WaterLogEntry(
        id: id,
        recordedDay: day,
        amount: WaterAmount.millilitres(data['millilitres'] as int),
      );
    } catch (_) {
      throw const RedactedFailure(FailureCode.corruptData);
    }
  }

  static RecordIdentity _identity(RecordId id) => RecordIdentity(
    namespace: 'water_logs',
    recordId: id.value,
    field: 'encrypted_payload',
  );

  Future<T> _guarded<T>(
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
    } on WaterLogConflict {
      rethrow;
    } on WaterHistoryCapacityExceeded {
      rethrow;
    } catch (_) {
      throw const RedactedFailure(FailureCode.ioFailure);
    }
  }
}
