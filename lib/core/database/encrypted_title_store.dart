import 'dart:convert';
import 'dart:typed_data';

import 'package:drift/drift.dart';

import '../domain/repositories.dart';
import '../errors/redacted_failure.dart';
import '../security/life_os_crypto_channel.dart';
import '../security/record_envelope.dart';
import '../security/record_identity.dart';
import 'app_database.dart';

enum PrivateTitleKind {
  task('tasks'),
  habit('habits');

  const PrivateTitleKind(this.table);
  final String table;
}

/// A capability for one authenticated session generation. A real session
/// coordinator must invalidate all leases on lock and on backgrounding.
/// No default lease or production provider is exposed by this repository.
abstract interface class PrivateAccessLease {
  void requireActive();
}

final class PrivateTitleSnapshot {
  const PrivateTitleSnapshot({
    required this.id,
    required this.title,
    required this.revision,
  });

  final RecordId id;
  final String title;

  /// Compare-and-swap token. It is not a clinical or user-facing date.
  final int revision;
}

final class PrivateTitleConflict implements Exception {
  const PrivateTitleConflict();

  @override
  String toString() => 'LifeOS record changed; reload before editing';
}

/// Initial P04/P05 record adapter for private task/habit titles. The caller
/// owns generated opaque IDs and user/session authorization; this adapter
/// never initializes a key and never persists unencrypted user text.
final class EncryptedTitleStore {
  EncryptedTitleStore({
    required LifeOsDatabase database,
    required RecordCrypto crypto,
    required PrivateTitleKind kind,
    DateTime Function()? clock,
  }) : _database = database,
       _crypto = crypto,
       _kind = kind,
       _clock = clock ?? DateTime.now;

  final LifeOsDatabase _database;
  final RecordCrypto _crypto;
  final PrivateTitleKind _kind;
  final DateTime Function() _clock;

  RecordIdentity _identity(RecordId id) => RecordIdentity(
    namespace: _kind.table,
    recordId: id.value,
    field: 'encrypted_payload',
  );

  Future<PrivateTitleSnapshot?> read(
    PrivateAccessLease lease,
    RecordId id,
  ) async {
    lease.requireActive();
    final identity = _identity(id);
    try {
      final row = await _database
          .customSelect(
            'SELECT encrypted_payload, updated_at_ms FROM ${_kind.table} WHERE id = ?',
            variables: [Variable<String>(id.value)],
          )
          .getSingleOrNull();
      lease.requireActive();
      if (row == null) return null;
      final envelope = row.read<Uint8List>('encrypted_payload');
      RecordEnvelope.validate(envelope);
      final plaintext = await _crypto.open(identity, envelope);
      try {
        lease.requireActive();
        return PrivateTitleSnapshot(
          id: id,
          title: _decode(plaintext),
          revision: row.read<int>('updated_at_ms'),
        );
      } finally {
        plaintext.fillRange(0, plaintext.length, 0);
      }
    } on RedactedFailure {
      rethrow;
    } catch (_) {
      throw const RedactedFailure(FailureCode.ioFailure);
    }
  }

  Future<PrivateTitleSnapshot> create(
    PrivateAccessLease lease, {
    required RecordId id,
    required String title,
  }) async {
    lease.requireActive();
    final identity = _identity(id);
    final normalized = _normalize(title);
    final encrypted = await _encode(identity, normalized);
    final stamp = _clock().millisecondsSinceEpoch;
    try {
      await _database.transaction(() async {
        lease.requireActive();
        // An existing ID is a conflict, never a return of unrelated content.
        final count = await _database.customUpdate(
          'INSERT INTO ${_kind.table} '
          '(id, encrypted_payload, created_at_ms, updated_at_ms) '
          'VALUES (?, ?, ?, ?) ON CONFLICT(id) DO NOTHING',
          variables: [
            Variable<String>(id.value),
            Variable<Uint8List>(encrypted),
            Variable<int>(stamp),
            Variable<int>(stamp),
          ],
          updates: {
            switch (_kind) {
              PrivateTitleKind.task => _database.tasks,
              PrivateTitleKind.habit => _database.habits,
            },
          },
          updateKind: UpdateKind.insert,
        );
        lease.requireActive();
        if (count != 1) throw const PrivateTitleConflict();
      });
      lease.requireActive();
      return PrivateTitleSnapshot(id: id, title: normalized, revision: stamp);
    } on RedactedFailure {
      rethrow;
    } on PrivateTitleConflict {
      rethrow;
    } catch (_) {
      throw const RedactedFailure(FailureCode.ioFailure);
    }
  }

  Future<PrivateTitleSnapshot> rename(
    PrivateAccessLease lease, {
    required RecordId id,
    required int expectedRevision,
    required String title,
  }) async {
    lease.requireActive();
    final identity = _identity(id);
    final normalized = _normalize(title);
    final encrypted = await _encode(identity, normalized);
    final now = _clock().millisecondsSinceEpoch;
    final nextRevision = now > expectedRevision ? now : expectedRevision + 1;
    if (nextRevision <= expectedRevision) {
      throw const RedactedFailure(FailureCode.invalidInput);
    }
    try {
      await _database.transaction(() async {
        lease.requireActive();
        // Refuse to overwrite corrupted or newer payload versions.
        final current = await read(lease, id);
        if (current == null || current.revision != expectedRevision) {
          throw const PrivateTitleConflict();
        }
        lease.requireActive();
        final count = await _database.customUpdate(
          'UPDATE ${_kind.table} SET encrypted_payload = ?, updated_at_ms = ? '
          'WHERE id = ? AND updated_at_ms = ?',
          variables: [
            Variable<Uint8List>(encrypted),
            Variable<int>(nextRevision),
            Variable<String>(id.value),
            Variable<int>(expectedRevision),
          ],
          updates: {
            switch (_kind) {
              PrivateTitleKind.task => _database.tasks,
              PrivateTitleKind.habit => _database.habits,
            },
          },
          updateKind: UpdateKind.update,
        );
        lease.requireActive();
        if (count != 1) throw const PrivateTitleConflict();
      });
      lease.requireActive();
      return PrivateTitleSnapshot(
        id: id,
        title: normalized,
        revision: nextRevision,
      );
    } on RedactedFailure {
      rethrow;
    } on PrivateTitleConflict {
      rethrow;
    } catch (_) {
      throw const RedactedFailure(FailureCode.ioFailure);
    }
  }

  Future<Uint8List> _encode(RecordIdentity identity, String title) async {
    final plaintext = Uint8List.fromList(
      utf8.encode(jsonEncode({'version': 1, 'title': title})),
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

  static String _normalize(String title) {
    final value = title.trim();
    final controls = RegExp(r'[\x00-\x1f\x7f]');
    if (value.isEmpty || value.length > 160 || controls.hasMatch(value)) {
      throw const RedactedFailure(FailureCode.invalidInput);
    }
    return value;
  }

  static String _decode(Uint8List plaintext) {
    try {
      final value = jsonDecode(utf8.decode(plaintext));
      if (value is! Map<String, dynamic> ||
          value.length != 2 ||
          value['version'] != 1 ||
          value['title'] is! String) {
        throw const FormatException('Invalid private title record');
      }
      final title = value['title'] as String;
      if (_normalize(title) != title) {
        throw const FormatException('Invalid private title record');
      }
      return title;
    } catch (_) {
      throw const RedactedFailure(FailureCode.corruptData);
    }
  }
}
