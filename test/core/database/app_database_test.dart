import 'dart:io';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/core/database/app_database.dart';

void main() {
  test(
    'fresh creation records v1, enables foreign keys and has all tables',
    () async {
      final db = LifeOsDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await db.ready();

      final tables = await db
          .customSelect("SELECT name FROM sqlite_master WHERE type = 'table'")
          .get();
      expect(db.allTables.length, 36);
      expect(
        tables.map((row) => row.read<String>('name')),
        containsAll(['tasks', 'vault_documents', 'financial_accounts']),
      );

      final migration =
          (await db
                  .customSelect('SELECT version FROM schema_migrations')
                  .getSingle())
              .read<int>('version');
      expect(migration, 1);

      expect(
        (await db.customSelect('PRAGMA foreign_keys').getSingle()).read<int>(
          'foreign_keys',
        ),
        1,
      );
      expect(await db.customSelect('PRAGMA foreign_key_check').get(), isEmpty);
    },
  );

  test('foreign key violation rolls back entire transaction', () async {
    final db = LifeOsDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await db.ready();

    final payload = Uint8List.fromList([1, 2, 3]); // Synthetic non-secret BLOB.
    await expectLater(
      db.transaction(() async {
        await db.customStatement(
          'INSERT INTO tasks '
          '(id, encrypted_payload, created_at_ms, updated_at_ms) '
          'VALUES (?, ?, 1, 1)',
          ['fixture-task', payload],
        );
        await db.customStatement(
          'INSERT INTO subtasks '
          '(id, task_id, encrypted_payload, created_at_ms, updated_at_ms) '
          'VALUES (?, ?, ?, 1, 1)',
          ['fixture-subtask', 'missing-task', payload],
        );
      }),
      throwsA(isA<Exception>()),
    );
    expect(await db.customSelect('SELECT id FROM tasks').get(), isEmpty);
    expect(await db.customSelect('PRAGMA foreign_key_check').get(), isEmpty);
  });

  test(
    'app-private opener with controlled file preserves committed data',
    () async {
      final dir = await Directory.systemTemp.createTemp('lifeos-db-');
      addTearDown(() => dir.delete(recursive: true));
      final file = File('${dir.path}/fixture.sqlite');

      final original = await LifeOsDatabase.open(file);
      try {
        await original.ready();
        await original.customStatement(
          'INSERT INTO accepted_mutations VALUES (?, ?)',
          ['fixture-operation', 1],
        );
      } finally {
        await original.close();
      }

      final reopened = await LifeOsDatabase.open(file);
      try {
        await reopened.ready();
        final record = await reopened
            .customSelect('SELECT action_id FROM accepted_mutations')
            .getSingle();
        expect(record.read<String>('action_id'), 'fixture-operation');
      } finally {
        await reopened.close();
      }
    },
  );

  test(
    'newer or unversioned existing schema is refused without reset',
    () async {
      for (final version in [2, 0]) {
        final dir = await Directory.systemTemp.createTemp('lifeos-version-');
        try {
          final file = File('${dir.path}/fixture.sqlite');
          final original = LifeOsDatabase(NativeDatabase(file));
          try {
            await original.ready();
            await original.customStatement(
              'INSERT INTO accepted_mutations VALUES (?, ?)',
              ['fixture-operation', 1],
            );
            // Test fixture only: simulate an unsupported schema marker.
            await original.customStatement('PRAGMA user_version = $version');
          } finally {
            await original.close();
          }
          final originalBytes = await file.readAsBytes();
          final db = LifeOsDatabase(NativeDatabase(file));
          try {
            final expected = version == 0
                ? DatabaseFailure.unversionedExistingData
                : DatabaseFailure.unsupportedVersion;
            await expectLater(
              db.ready(),
              throwsA(
                isA<DatabaseOpenException>().having(
                  (e) => e.failure,
                  'failure',
                  expected,
                ),
              ),
            );
          } finally {
            await db.close();
          }
          expect(await file.readAsBytes(), orderedEquals(originalBytes));
        } finally {
          await dir.delete(recursive: true);
        }
      }
    },
  );

  test('preexisting foreign-key violation blocks opening and preserves file', () async {
    final dir = await Directory.systemTemp.createTemp('lifeos-orphan-');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/fixture.sqlite');

    final corruptFixture = LifeOsDatabase(NativeDatabase(file));
    try {
      await corruptFixture.ready();
      // Simulate a corrupted legacy/external fixture, NEVER normal app writes.
      await corruptFixture.customStatement('PRAGMA foreign_keys = OFF');
      await corruptFixture.customStatement(
        'INSERT INTO subtasks '
        '(id, task_id, encrypted_payload, created_at_ms, updated_at_ms) '
        'VALUES (?, ?, ?, 1, 1)',
        [
          'fixture-subtask',
          'missing',
          Uint8List.fromList([1]),
        ],
      );
    } finally {
      await corruptFixture.close();
    }
    final originalBytes = await file.readAsBytes();

    final db = LifeOsDatabase(NativeDatabase(file));
    try {
      await expectLater(
        db.ready(),
        throwsA(
          isA<DatabaseOpenException>().having(
            (e) => e.failure,
            'failure',
            DatabaseFailure.integrityFailure,
          ),
        ),
      );
    } finally {
      await db.close();
    }
    expect(await file.readAsBytes(), orderedEquals(originalBytes));
  });
}
