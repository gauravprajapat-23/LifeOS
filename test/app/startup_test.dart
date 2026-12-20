import 'dart:async';

import 'package:drift/native.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/app/bootstrap/database_provider.dart';
import 'package:lifeos/app/bootstrap/preferences_provider.dart';
import 'package:lifeos/core/domain/repositories.dart';
import 'package:lifeos/app/lifeos_app.dart';
import 'package:lifeos/app/setup/setup_screen.dart';
import 'package:lifeos/app/bootstrap/security_provider.dart';
import 'package:lifeos/core/security/life_os_crypto_channel.dart';
import 'package:lifeos/core/database/app_database.dart';

void main() {
  test(
    'Riverpod exposes persisted preferences after opening real Drift',
    () async {
      final db = LifeOsDatabase(NativeDatabase.memory());
      final container = ProviderContainer(
        overrides: [
          databaseProvider.overrideWith((ref) async {
            await db.ready();
            return db;
          }),
        ],
      );
      final subscription = container.listen(
        preferencesRepositoryProvider,
        (_, __) {},
      );
      try {
        final repository = await container.read(
          preferencesRepositoryProvider.future,
        );
        expect((await repository.read()).theme, ThemePreference.system);
        await repository.save(AppPreferences(theme: ThemePreference.dark));
        expect((await repository.read()).theme, ThemePreference.dark);
      } finally {
        subscription.close();
        container.dispose();
        await db.close();
      }
    },
  );
  testWidgets('ready database and privacy navigation', (tester) async {
    final db = LifeOsDatabase(NativeDatabase.memory());
    // Widget tests exercise navigation and rendering with a lazy DB fixture.
    // Real database I/O is exercised outside Flutter's fake-async zone below.
    addTearDown(db.close);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWith((ref) async => db),
          appPreferencesProvider.overrideWith(
            (ref) => Stream.value(AppPreferences()),
          ),
          cryptoStateProvider.overrideWith(
            (ref) async => CryptoState.uninitialized,
          ),
        ],
        child: const LifeOsApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('storage-ready')), findsOneWidget);
    await tester.tap(find.text('Storage and privacy information'));
    await tester.pumpAndSettle();
    expect(find.text('Storage and privacy'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('storage-ready')), findsOneWidget);
  });

  testWidgets(
    'compact public storage can scroll to Privacy and back to Setup',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 250);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final db = LifeOsDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseProvider.overrideWith((_) async => db),
            appPreferencesProvider.overrideWith(
              (_) => Stream.value(AppPreferences()),
            ),
            cryptoStateProvider.overrideWith(
              (_) async => CryptoState.uninitialized,
            ),
          ],
          child: const LifeOsApp(),
        ),
      );
      await tester.pumpAndSettle();
      final privacy = find.text('Storage and privacy information');
      final storageScroll = find.byType(Scrollable);
      expect(privacy.hitTestable(), findsNothing);
      await tester.scrollUntilVisible(privacy, 100, scrollable: storageScroll);
      await tester.pumpAndSettle();
      expect(privacy.hitTestable(), findsOneWidget);
      await tester.tap(privacy);
      await tester.pumpAndSettle();
      expect(find.text('Storage and privacy'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();
      final setup = find.text('Set up LifeOS');
      await tester.scrollUntilVisible(setup, -100, scrollable: storageScroll);
      await tester.pumpAndSettle();
      expect(setup.hitTestable(), findsOneWidget);
      await tester.tap(setup);
      await tester.pumpAndSettle();
      expect(find.text('Step 1 of 5'), findsOneWidget);
    },
  );

  testWidgets('database error shows recovery without leaking failure', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWith(
            (ref) async => throw StateError('private/path/record'),
          ),
          appPreferencesProvider.overrideWith(
            (ref) => Stream.value(AppPreferences()),
          ),
        ],
        child: const LifeOsApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Local storage could not be opened.'), findsOneWidget);
    expect(find.text('private/path/record'), findsNothing);
    expect(find.text('Retry storage check'), findsOneWidget);
    expect(find.byKey(const Key('storage-ready')), findsNothing);
  });

  testWidgets('storage retry shows progress until the database opens', (
    tester,
  ) async {
    final db = LifeOsDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final retryOpen = Completer<LifeOsDatabase>();
    var attempts = 0;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWith((_) async {
            if (++attempts == 1) throw StateError('Synthetic open failure');
            return retryOpen.future;
          }),
          appPreferencesProvider.overrideWith(
            (_) => Stream.value(AppPreferences()),
          ),
          cryptoStateProvider.overrideWith(
            (_) async => CryptoState.uninitialized,
          ),
        ],
        child: const LifeOsApp(),
      ),
    );
    await tester.pumpAndSettle();
    final retry = find.text('Retry storage check');
    final retryAction = tester
        .widget<FilledButton>(
          find.widgetWithText(FilledButton, 'Retry storage check'),
        )
        .onPressed!;
    await tester.tap(retry);
    await tester.pump();
    await tester.pump();
    expect(find.text('Checking local storage…'), findsOneWidget);
    expect(retry, findsNothing);
    expect(find.byKey(const Key('storage-ready')), findsNothing);
    retryAction();
    await tester.pump();
    expect(attempts, 2);

    retryOpen.complete(db);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('storage-ready')), findsOneWidget);
    expect(attempts, 2);
  });

  for (final throws in [true, false]) {
    testWidgets('Device storage retries a failed key status (throw: $throws)', (
      tester,
    ) async {
      final db = LifeOsDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      var opens = 0;
      var inspections = 0;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseProvider.overrideWith((_) async {
              opens++;
              return db;
            }),
            appPreferencesProvider.overrideWith(
              (_) => Stream.value(
                AppPreferences(onboarding: OnboardingState.completed),
              ),
            ),
            cryptoStateProvider.overrideWith((_) async {
              if (++inspections == 1) {
                if (throws) throw StateError('private/test-only diagnostic');
                return CryptoState.unavailable;
              }
              return CryptoState.ready;
            }),
          ],
          child: const LifeOsApp(),
        ),
      );
      await tester.pumpAndSettle();
      for (var i = 0; i < 2; i++) {
        await tester.tap(find.text('Device storage'));
        await tester.pumpAndSettle();
        if (i == 0) {
          await tester.pageBack();
          await tester.pumpAndSettle();
        }
      }
      expect(inspections, 1);
      expect(
        find.textContaining('Private key state unavailable'),
        findsOneWidget,
      );
      expect(find.textContaining('private/test-only diagnostic'), findsNothing);
      final retry = find.text('Retry key status');
      expect(retry, findsOneWidget);
      await tester.tap(retry);
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Device key is accessible. Private features remain disabled.',
        ),
        findsOneWidget,
      );
      expect(retry, findsNothing);
      expect(inspections, 2);
      expect(opens, 1);
    });
  }

  for (final failDatabase in [true, false]) {
    testWidgets(
      failDatabase
          ? 'setup retry reopens a failed database'
          : 'setup retry does not reopen a healthy database',
      (tester) async {
        final db = LifeOsDatabase(NativeDatabase.memory());
        addTearDown(db.close);
        var opens = 0;
        var reads = 0;
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              databaseProvider.overrideWith((ref) async {
                if (++opens == 1 && failDatabase) {
                  throw StateError('database unavailable');
                }
                return db;
              }),
              appPreferencesProvider.overrideWith((ref) async* {
                await ref.watch(databaseProvider.future);
                if (++reads == 1 && !failDatabase) {
                  throw StateError('preferences unavailable');
                }
                yield AppPreferences();
              }),
            ],
            child: const MaterialApp(home: SetupScreen()),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Settings unavailable'), findsOneWidget);
        await tester.tap(find.text('Retry'));
        await tester.pumpAndSettle();
        expect(find.text('Settings unavailable'), findsNothing);
        expect(find.text('Continue'), findsOneWidget);
        expect(opens, failDatabase ? 2 : 1);
        expect(reads, failDatabase ? 1 : 2);
      },
    );
  }
}
