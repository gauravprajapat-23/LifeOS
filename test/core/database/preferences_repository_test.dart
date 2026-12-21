import 'dart:async';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/core/database/app_database.dart';
import 'package:lifeos/core/database/preferences_repository.dart';
import 'package:lifeos/core/domain/repositories.dart';

void main() {
  late LifeOsDatabase db;
  late DriftPreferencesRepository repository;

  setUp(() async {
    db = LifeOsDatabase(NativeDatabase.memory());
    await db.ready();
    repository = DriftPreferencesRepository(
      db,
      clock: () => DateTime.utc(2027, 1, 1),
    );
  });
  tearDown(() async => db.close());

  test(
    'no record returns unconfigured defaults without creating activity',
    () async {
      final prefs = await repository.read();
      expect(prefs.theme, ThemePreference.system);
      expect(prefs.locale, LocalePreference.system);
      expect(prefs.onboarding, OnboardingState.notStarted);
      expect(prefs.modules, isEmpty);
      expect(
        await db.customSelect('SELECT id FROM user_preferences').get(),
        isEmpty,
      );
      expect(await db.customSelect('SELECT id FROM tasks').get(), isEmpty);
    },
  );

  test('save persists and watch emits committed preference snapshot', () async {
    final updates = StreamIterator(repository.watch());
    addTearDown(updates.cancel);
    expect(await updates.moveNext(), isTrue);
    expect(updates.current.theme, ThemePreference.system);

    await repository.save(
      AppPreferences(
        theme: ThemePreference.amoled,
        locale: LocalePreference.hi,
        onboarding: OnboardingState.completed,
        modules: {PersonalModule.planner: true, PersonalModule.finance: false},
      ),
    );

    expect(
      await updates.moveNext().timeout(const Duration(seconds: 5)),
      isTrue,
    );
    expect(updates.current.theme, ThemePreference.amoled);
    expect(updates.current.locale, LocalePreference.hi);
    expect(updates.current.onboarding, OnboardingState.completed);
    expect(updates.current.modules, {
      PersonalModule.planner: true,
      PersonalModule.finance: false,
    });
    final persisted = await repository.read();
    expect(persisted.modules, updates.current.modules);
  });

  test('file reopen keeps saved setup and explicit module choices', () async {
    final dir = await Directory.systemTemp.createTemp('lifeos-prefs-');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/preferences.sqlite');
    final first = await LifeOsDatabase.open(file);
    try {
      await first.ready();
      await DriftPreferencesRepository(first).save(
        AppPreferences(
          theme: ThemePreference.dark,
          locale: LocalePreference.hi,
          onboarding: OnboardingState.skipped,
          modules: {PersonalModule.planner: true, PersonalModule.habits: false},
        ),
      );
    } finally {
      await first.close();
    }

    final second = await LifeOsDatabase.open(file);
    try {
      await second.ready();
      final restored = await DriftPreferencesRepository(second).read();
      expect(restored.theme, ThemePreference.dark);
      expect(restored.locale, LocalePreference.hi);
      expect(restored.onboarding, OnboardingState.skipped);
      expect(restored.modules, {
        PersonalModule.planner: true,
        PersonalModule.habits: false,
      });
    } finally {
      await second.close();
    }
  });

  test('save replaces old module snapshot and preserves singleton', () async {
    await repository.save(
      AppPreferences(modules: {PersonalModule.planner: true}),
    );
    await repository.save(
      AppPreferences(
        theme: ThemePreference.dark,
        modules: {PersonalModule.habits: true},
      ),
    );
    final saved = await repository.read();
    expect(saved.theme, ThemePreference.dark);
    expect(saved.modules, {PersonalModule.habits: true});
    expect(
      (await db
              .customSelect('SELECT count(*) AS n FROM user_preferences')
              .getSingle())
          .read<int>('n'),
      1,
    );
  });

  test(
    'partial preference save failure preserves original complete snapshot',
    () async {
      await repository.save(
        AppPreferences(
          theme: ThemePreference.dark,
          locale: LocalePreference.en,
          modules: {PersonalModule.planner: true},
        ),
      );
      // Failure injection after the singleton update and module deletion.
      await db.customStatement(
        'CREATE TRIGGER fixture_reject_habits BEFORE INSERT ON enabled_modules '
        "WHEN NEW.module_key = 'habits' "
        "BEGIN SELECT RAISE(ABORT, 'synthetic test failure'); END",
      );
      await expectLater(
        repository.save(
          AppPreferences(
            theme: ThemePreference.light,
            locale: LocalePreference.hi,
            modules: {PersonalModule.habits: true},
          ),
        ),
        throwsA(isA<Exception>()),
      );
      final saved = await repository.read();
      expect(saved.theme, ThemePreference.dark);
      expect(saved.locale, LocalePreference.en);
      expect(saved.modules, {PersonalModule.planner: true});
    },
  );
}
