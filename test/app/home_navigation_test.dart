import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lifeos/app/bootstrap/database_provider.dart';
import 'package:lifeos/app/bootstrap/preferences_provider.dart';
import 'package:lifeos/app/bootstrap/security_provider.dart';
import 'package:lifeos/app/lifeos_app.dart';
import 'package:lifeos/app/navigation/app_router.dart';
import 'package:lifeos/core/database/app_database.dart';
import 'package:lifeos/core/domain/repositories.dart';
import 'package:lifeos/core/security/life_os_crypto_channel.dart';

void main() {
  testWidgets('saved setup opens Home and Settings edits return to Home', (
    tester,
  ) async {
    final repo = _MemoryPreferences(
      AppPreferences(
        onboarding: OnboardingState.completed,
        modules: {PersonalModule.planner: true},
      ),
    );
    await _mount(tester, repo);
    expect(find.byKey(const Key('lifeos-home')), findsOneWidget);
    expect(find.text('Device setup'), findsNothing);
    expect(find.text('1 selected in Settings.'), findsOneWidget);

    await _tapAndSettle(tester, 'Settings');
    final planner = find.widgetWithText(SwitchListTile, 'Planner');
    final habits = find.widgetWithText(SwitchListTile, 'Habits');
    await tester.scrollUntilVisible(planner, 140);
    expect(tester.widget<SwitchListTile>(planner).value, isTrue);
    await tester.scrollUntilVisible(habits, 100);
    await tester.tap(habits);
    await tester.pumpAndSettle();
    await _tapAndSettle(tester, 'Save');
    expect(find.byKey(const Key('lifeos-home')), findsOneWidget);
    expect(find.text('2 selected in Settings.'), findsOneWidget);
    expect((await repo.read()).modules[PersonalModule.habits], isTrue);

    await _tapAndSettle(tester, 'Device storage');
    expect(find.text('Device setup'), findsOneWidget);
    expect(find.text('Set up LifeOS'), findsNothing);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('lifeos-home')), findsOneWidget);
  });

  testWidgets('finishing first setup saves module preferences and opens Home', (
    tester,
  ) async {
    final repo = _MemoryPreferences(AppPreferences());
    await _mount(tester, repo);
    expect(find.text('Device setup'), findsOneWidget);
    await _tapAndSettle(tester, 'Set up LifeOS');
    await _tapAndSettle(tester, 'Continue');
    await _tapAndSettle(tester, 'Continue');
    final planner = find.widgetWithText(SwitchListTile, 'Planner');
    await tester.scrollUntilVisible(planner, 100);
    await tester.tap(planner);
    await tester.pumpAndSettle();
    await _tapAndSettle(tester, 'Continue');
    await _tapAndSettle(tester, 'Continue');
    await _tapAndSettle(tester, 'Save');

    expect(find.byKey(const Key('lifeos-home')), findsOneWidget);
    expect(find.text('1 selected in Settings.'), findsOneWidget);
    final preferences = await repo.read();
    expect(preferences.onboarding, OnboardingState.completed);
    expect(preferences.modules[PersonalModule.planner], isTrue);
  });

  testWidgets('skipping setup opens Home but does not unlock private routes', (
    tester,
  ) async {
    final repo = _MemoryPreferences(AppPreferences());
    await _mount(tester, repo);
    await _tapAndSettle(tester, 'Set up LifeOS');
    await _tapAndSettle(tester, 'Skip setup');
    expect((await repo.read()).onboarding, OnboardingState.skipped);
    final home = find.byKey(const Key('lifeos-home'));
    expect(home, findsOneWidget);
    final container = ProviderScope.containerOf(tester.element(home));
    container.read(routerProvider).go('/today');
    await tester.pumpAndSettle();
    expect(find.text('Page unavailable'), findsOneWidget);
  });

  testWidgets(
    'failed Settings save is visible without scrolling and can retry',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 700));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final repo = _MemoryPreferences(
        AppPreferences(onboarding: OnboardingState.completed),
        failFirstSave: true,
      );
      await _mount(tester, repo);
      await _tapAndSettle(tester, 'Settings');
      await _tapAndSettle(tester, 'Dark');
      await _tapAndSettle(tester, 'Save');
      final failure = find.text('Could not save');
      expect(failure, findsOneWidget);
      final notice = tester.getRect(failure);
      expect(notice.top, greaterThanOrEqualTo(0));
      expect(notice.bottom, lessThan(tester.getTopLeft(find.text('Save')).dy));
      expect((await repo.read()).theme, ThemePreference.system);
      expect(repo.writes, 0);
      await _tapAndSettle(tester, 'Save');
      expect(find.byKey(const Key('lifeos-home')), findsOneWidget);
      expect((await repo.read()).theme, ThemePreference.dark);
      expect(repo.writes, 1);
    },
  );

  testWidgets('two queued Continue events never save past the setup review', (
    tester,
  ) async {
    final repo = _MemoryPreferences(
      AppPreferences(onboarding: OnboardingState.inProgress),
    );
    await _mount(tester, repo);
    await _tapAndSettle(tester, 'Set up LifeOS');
    expect(find.text('Step 2 of 5'), findsOneWidget);
    await _tapAndSettle(tester, 'Continue');
    await _tapAndSettle(tester, 'Continue');
    expect(find.text('Step 4 of 5'), findsOneWidget);

    final callback = tester
        .widget<FilledButton>(find.widgetWithText(FilledButton, 'Continue'))
        .onPressed!;
    callback();
    callback();
    await tester.pumpAndSettle();

    expect(find.text('Step 5 of 5'), findsOneWidget);
    expect(repo.writes, 0);
    expect((await repo.read()).onboarding, OnboardingState.inProgress);
    await _tapAndSettle(tester, 'Save');
    expect(find.byKey(const Key('lifeos-home')), findsOneWidget);
    expect((await repo.read()).onboarding, OnboardingState.completed);
    expect(repo.writes, 1);
  });

  testWidgets('two queued Previous events cannot underflow the setup step', (
    tester,
  ) async {
    final repo = _MemoryPreferences(
      AppPreferences(onboarding: OnboardingState.inProgress),
    );
    await _mount(tester, repo);
    await _tapAndSettle(tester, 'Set up LifeOS');
    expect(find.text('Step 2 of 5'), findsOneWidget);
    final callback = tester
        .widget<OutlinedButton>(find.widgetWithText(OutlinedButton, 'Previous'))
        .onPressed!;
    callback();
    callback();
    await tester.pumpAndSettle();

    expect(find.text('Step 1 of 5'), findsOneWidget);
    expect(find.text('Step 0 of 5'), findsNothing);
    expect(find.text('Previous'), findsNothing);
    expect(repo.writes, 0);
  });

  testWidgets('stale setup cannot overwrite completed onboarding', (
    tester,
  ) async {
    final repo = _MemoryPreferences(
      AppPreferences(onboarding: OnboardingState.inProgress),
    )..holdWatchUpdates = true;
    await _mount(tester, repo);
    await _tapAndSettle(tester, 'Set up LifeOS');
    for (var step = 0; step < 3; step++) {
      await _tapAndSettle(tester, 'Continue');
    }
    await _tapAndSettle(tester, 'Save');
    expect((await repo.read()).onboarding, OnboardingState.completed);
    expect(repo.writes, 1);

    await _tapAndSettle(tester, 'Set up LifeOS');
    await _tapAndSettle(tester, 'Skip setup');
    expect((await repo.read()).onboarding, OnboardingState.completed);
    expect(repo.writes, 1);
    repo.publishCurrent();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('lifeos-home')), findsOneWidget);
  });

  testWidgets('privacy starts at the top after scrolling module settings', (
    tester,
  ) async {
    final repo = _MemoryPreferences(
      AppPreferences(onboarding: OnboardingState.inProgress),
    );
    await _mount(tester, repo);
    await _tapAndSettle(tester, 'Set up LifeOS');
    await _tapAndSettle(tester, 'Continue');
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 360);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpAndSettle();

    final scrollable = find.descendant(
      of: find.byType(ListView),
      matching: find.byType(Scrollable),
    );
    ScrollPosition position() =>
        tester.state<ScrollableState>(scrollable).position;
    await tester.scrollUntilVisible(
      find.text('Recap'),
      140,
      scrollable: scrollable,
    );
    await tester.pumpAndSettle();
    expect(position().pixels, greaterThan(0));

    await _tapAndSettle(tester, 'Continue');
    expect(position().maxScrollExtent, greaterThan(0));
    expect(position().pixels, 0);
    expect(find.text('Step 4 of 5').hitTestable(), findsOneWidget);
    expect(repo.writes, 0);
  });

  testWidgets('preference recovery keeps the last saved language and theme', (
    tester,
  ) async {
    tester.platformDispatcher.localeTestValue = const Locale('en', 'US');
    addTearDown(tester.platformDispatcher.clearLocaleTestValue);
    final repo = _MemoryPreferences(
      AppPreferences(
        onboarding: OnboardingState.completed,
        theme: ThemePreference.dark,
        locale: LocalePreference.hi,
      ),
    );
    await _mount(tester, repo);
    final home = find.byKey(const Key('lifeos-home'));
    expect(home, findsOneWidget);
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.dark,
    );

    repo.failCurrentWatch();
    await tester.pumpAndSettle();
    expect(home, findsNothing);
    expect(find.text('प्राथमिकताएँ उपलब्ध नहीं हैं'), findsOneWidget);
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.dark,
    );
    await _tapAndSettle(tester, 'फिर कोशिश करें');
    expect(home, findsOneWidget);
    expect(repo.writes, 0);
  });

  testWidgets('settings retry preserves edits and merges unedited choices', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(800, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final repo = _MemoryPreferences(
      AppPreferences(onboarding: OnboardingState.completed),
    );
    await _mount(tester, repo);
    await _tapAndSettle(tester, 'Settings');
    await _tapAndSettle(tester, 'Dark');
    final habits = find.widgetWithText(SwitchListTile, 'Habits');
    await tester.scrollUntilVisible(habits, 100);
    await tester.tap(habits.hitTestable());
    await tester.pumpAndSettle();
    expect(tester.widget<SwitchListTile>(habits).value, isTrue);

    repo.failCurrentWatch();
    await tester.pumpAndSettle();
    expect(find.text('Settings unavailable'), findsOneWidget);
    expect(find.text('Save'), findsNothing);
    expect(repo.writes, 0);
    repo.replaceOutsideForm(
      AppPreferences(
        onboarding: OnboardingState.completed,
        modules: {PersonalModule.planner: true},
      ),
    );

    await _tapAndSettle(tester, 'Retry');
    expect(repo.writes, 0);
    final dark = find.widgetWithText(ListTile, 'Dark');
    await tester.scrollUntilVisible(dark, 100);
    expect(tester.widget<ListTile>(dark).selected, isTrue);
    final planner = find.widgetWithText(SwitchListTile, 'Planner');
    await tester.scrollUntilVisible(planner, 100);
    expect(tester.widget<SwitchListTile>(planner).value, isTrue);
    await tester.scrollUntilVisible(habits, 100);
    expect(tester.widget<SwitchListTile>(habits).value, isTrue);

    await _tapAndSettle(tester, 'Save');
    expect(repo.writes, 1);
    final saved = await repo.read();
    expect(saved.theme, ThemePreference.dark);
    expect(saved.modules[PersonalModule.planner], isTrue);
    expect(saved.modules[PersonalModule.habits], isTrue);
    expect(saved.onboarding, OnboardingState.completed);
  });

  testWidgets('setup retry returns to the edited wizard step', (tester) async {
    final repo = _MemoryPreferences(
      AppPreferences(onboarding: OnboardingState.inProgress),
    );
    await _mount(tester, repo);
    await _tapAndSettle(tester, 'Set up LifeOS');
    await _tapAndSettle(tester, 'Continue');
    expect(find.text('Step 3 of 5'), findsOneWidget);
    repo.failCurrentWatch();
    await tester.pumpAndSettle();
    expect(find.text('Continue'), findsNothing);
    await _tapAndSettle(tester, 'Retry');
    expect(find.text('Step 3 of 5'), findsOneWidget);
    expect(repo.writes, 0);
  });

  testWidgets('failed preferences read does not masquerade as first setup', (
    tester,
  ) async {
    final repo = _MemoryPreferences(
      AppPreferences(onboarding: OnboardingState.completed),
      failFirstWatch: true,
    );
    await _mount(tester, repo);
    expect(find.text('Preferences unavailable'), findsOneWidget);
    expect(find.text('Set up LifeOS'), findsNothing);
    await _tapAndSettle(tester, 'Retry preferences');
    expect(find.byKey(const Key('lifeos-home')), findsOneWidget);
    expect(repo.writes, 0);
  });
}

Future<void> _mount(WidgetTester tester, _MemoryPreferences repo) async {
  final db = LifeOsDatabase(NativeDatabase.memory());
  addTearDown(db.close);
  addTearDown(repo.close);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        databaseProvider.overrideWith((_) async => db),
        preferencesRepositoryProvider.overrideWith((_) async => repo),
        cryptoStateProvider.overrideWith(
          (_) async => CryptoState.uninitialized,
        ),
      ],
      child: const LifeOsApp(),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _tapAndSettle(WidgetTester tester, String label) async {
  await tester.tap(find.text(label).first);
  await tester.pumpAndSettle();
}

class _MemoryPreferences implements PreferencesRepository {
  _MemoryPreferences(
    this._value, {
    this.failFirstWatch = false,
    this.failFirstSave = false,
  });

  AppPreferences _value;
  bool failFirstWatch;
  bool failFirstSave;
  int writes = 0;
  bool holdWatchUpdates = false;
  final _changes = StreamController<AppPreferences>.broadcast();

  @override
  Future<AppPreferences> read() async => _value;

  @override
  Stream<AppPreferences> watch() async* {
    if (failFirstWatch) {
      failFirstWatch = false;
      throw StateError('Synthetic read failure');
    }
    yield _value;
    yield* _changes.stream;
  }

  @override
  Future<void> save(AppPreferences preferences) async {
    if (failFirstSave) {
      failFirstSave = false;
      throw StateError('Synthetic write failure');
    }
    _value = preferences;
    writes++;
    if (!holdWatchUpdates) publishCurrent();
  }

  void publishCurrent() => _changes.add(_value);

  void replaceOutsideForm(AppPreferences current) => _value = current;

  void failCurrentWatch() =>
      _changes.addError(StateError('Synthetic read failure'));

  Future<void> close() => _changes.close();
}
