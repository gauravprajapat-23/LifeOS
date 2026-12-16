import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

part 'app_database.g.dart';

/// Opening errors are deliberately redacted. Do not display or log raw SQL,
/// database paths, exception payloads or user data.
enum DatabaseFailure {
  unsupportedVersion,
  unversionedExistingData,
  schemaMismatch,
  integrityFailure,
  foreignKeysDisabled,
}

/// A database failure must preserve the original store for explicit recovery.
final class DatabaseOpenException implements Exception {
  const DatabaseOpenException(this.failure);

  final DatabaseFailure failure;

  @override
  String toString() => 'LifeOS database: ${failure.name}';
}

/// Application-owned local store. The composition root keeps one instance and
/// closes it on disposal/recovery. Presentation code must not run raw queries;
/// features use validated repository interfaces.
@DriftDatabase(include: {'schema_v1.drift'})
class LifeOsDatabase extends _$LifeOsDatabase {
  LifeOsDatabase(QueryExecutor executor) : super(executor);

  static const currentSchemaVersion = 1;

  /// The default path is application private. The optional file is intended for
  /// controlled test/staging paths, not arbitrary user-selected source files.
  /// Wait for [ready] before publishing repository providers.
  static Future<LifeOsDatabase> open([File? file]) async {
    final databaseFile = file ??
        File(p.join(
          (await getApplicationSupportDirectory()).path,
          'lifeos.sqlite',
        ));
    await databaseFile.parent.create(recursive: true);
    return LifeOsDatabase(
      NativeDatabase.createInBackground(
        databaseFile,
        logStatements: false,
        readPool: 0,
        setup: (rawDatabase) {
          rawDatabase.execute('PRAGMA foreign_keys = ON');
        },
      ),
    );
  }

  /// Trigger Drift's lazy opening and the migration/integrity gates. Errors
  /// propagate: never silently delete or recreate a failed store.
  Future<void> ready() async {
    await customSelect('SELECT 1 AS ready').getSingle();
  }

  @override
  int get schemaVersion => currentSchemaVersion;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (migrator) async {
          // A zero-version database with existing application objects is not a
          // clean installation. Refuse accidental reinitialization.
          final existingObjects = await _applicationObjects();
          if (existingObjects.isNotEmpty) {
            throw const DatabaseOpenException(
              DatabaseFailure.unversionedExistingData,
            );
          }
          await transaction(() async {
            await migrator.createAll();
            await customStatement(
              'INSERT INTO schema_migrations (version, applied_at_ms) '
              'VALUES (?, ?)',
              [currentSchemaVersion, DateTime.now().millisecondsSinceEpoch],
            );
          });
        },
        onUpgrade: (migrator, from, to) async {
          // v1 is the only supported schema. No blind fallback migration or
          // downgrade. Future versions must add tested incremental steps.
          throw const DatabaseOpenException(
            DatabaseFailure.unsupportedVersion,
          );
        },
        beforeOpen: (details) async {
          // Also handles externally supplied executors (unit tests) and
          // ensures this connection enforces FK constraints after migrating.
          await customStatement('PRAGMA foreign_keys = ON');
          final foreignKeys = await customSelect(
            'PRAGMA foreign_keys',
          ).getSingle();
          if (foreignKeys.read<int>('foreign_keys') != 1) {
            throw const DatabaseOpenException(
              DatabaseFailure.foreignKeysDisabled,
            );
          }

          final versions = await customSelect(
            'SELECT version FROM schema_migrations ORDER BY version',
          ).get();
          if (versions.length != 1 ||
              versions.single.read<int>('version') != schemaVersion) {
            throw const DatabaseOpenException(DatabaseFailure.schemaMismatch);
          }
          final existingTables = await customSelect(
            "SELECT name FROM sqlite_master WHERE type = 'table'",
          ).get();
          final existingNames = existingTables
              .map((row) => row.read<String>('name'))
              .toSet();
          final expected = allTables.map((table) => table.actualTableName);
          if (!existingNames.containsAll(expected)) {
            throw const DatabaseOpenException(DatabaseFailure.schemaMismatch);
          }

          // Validate committed SQLite integrity and relationships before access.
          // These are database checks, not proof that ciphertext authenticates.
          final integrity = await customSelect('PRAGMA quick_check(1)').get();
          if (integrity.length != 1 ||
              integrity.single.read<String>('quick_check') != 'ok') {
            throw const DatabaseOpenException(DatabaseFailure.integrityFailure);
          }
          final fkViolations = await customSelect(
            'PRAGMA foreign_key_check',
          ).get();
          if (fkViolations.isNotEmpty) {
            throw const DatabaseOpenException(DatabaseFailure.integrityFailure);
          }
        },
      );

  Future<List<QueryRow>> _applicationObjects() => customSelect(
        "SELECT name FROM sqlite_master "
        "WHERE type IN ('table', 'index', 'view', 'trigger') "
        "AND name NOT LIKE 'sqlite_%'",
      ).get();
}
