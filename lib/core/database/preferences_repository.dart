import 'package:drift/drift.dart';

import '../domain/repositories.dart';
import 'app_database.dart';

/// Functional adapter for non-sensitive preferences. Private feature data is
/// deliberately not writable through this adapter.
final class DriftPreferencesRepository implements PreferencesRepository {
  DriftPreferencesRepository(
    this._database, {
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final LifeOsDatabase _database;
  final DateTime Function() _clock;

  Selectable<QueryRow> get _query => _database.customSelect(
        'SELECT p.theme, p.locale, p.onboarding, m.module_key, m.enabled '
        'FROM user_preferences p '
        'LEFT JOIN enabled_modules m ON 1 = 1 '
        'WHERE p.id = 1 '
        'ORDER BY m.module_key',
        readsFrom: {
          _database.userPreferences,
          _database.enabledModules,
        },
      );

  @override
  Future<AppPreferences> read() async => _decode(await _query.get());

  @override
  Stream<AppPreferences> watch() => _query.watch().map(_decode);

  @override
  Future<void> save(AppPreferences preferences) async {
    final timestamp = _clock().millisecondsSinceEpoch;
    await _database.transaction(() async {
      await _database.customInsert(
        'INSERT INTO user_preferences '
        '(id, theme, locale, onboarding, created_at_ms, updated_at_ms) '
        'VALUES (1, ?, ?, ?, ?, ?) '
        'ON CONFLICT(id) DO UPDATE SET '
        'theme = excluded.theme, locale = excluded.locale, '
        'onboarding = excluded.onboarding, '
        'updated_at_ms = excluded.updated_at_ms',
        variables: [
          Variable<String>(preferences.theme.name),
          Variable<String>(preferences.locale.name),
          Variable<String>(preferences.onboarding.name),
          Variable<int>(timestamp),
          Variable<int>(timestamp),
        ],
        updates: {_database.userPreferences},
      );
      await _database.customUpdate(
        'DELETE FROM enabled_modules',
        updates: {_database.enabledModules},
        updateKind: UpdateKind.delete,
      );
      for (final entry in preferences.modules.entries) {
        await _database.customInsert(
          'INSERT INTO enabled_modules (module_key, enabled, updated_at_ms) '
          'VALUES (?, ?, ?)',
          variables: [
            Variable<String>(entry.key.name),
            Variable<int>(entry.value ? 1 : 0),
            Variable<int>(timestamp),
          ],
          updates: {_database.enabledModules},
        );
      }
    });
  }

  AppPreferences _decode(List<QueryRow> rows) {
    if (rows.isEmpty) return AppPreferences();
    final modules = <PersonalModule, bool>{};
    for (final row in rows) {
      final key = row.readNullable<String>('module_key');
      if (key != null) {
        modules[PersonalModule.values.byName(key)] =
            row.read<int>('enabled') == 1;
      }
    }
    final first = rows.first;
    return AppPreferences(
      theme: ThemePreference.values.byName(first.read<String>('theme')),
      locale: LocalePreference.values.byName(first.read<String>('locale')),
      onboarding:
          OnboardingState.values.byName(first.read<String>('onboarding')),
      modules: modules,
    );
  }
}
