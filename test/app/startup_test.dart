import 'package:drift/native.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/app/bootstrap/database_provider.dart';
import 'package:lifeos/app/bootstrap/preferences_provider.dart';
import 'package:lifeos/core/domain/repositories.dart';
import 'package:lifeos/app/lifeos_app.dart';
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
}
