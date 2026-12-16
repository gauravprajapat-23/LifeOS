import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/app/bootstrap/database_provider.dart';
import 'package:lifeos/app/lifeos_app.dart';
import 'package:lifeos/app/bootstrap/security_provider.dart';
import 'package:lifeos/core/security/life_os_crypto_channel.dart';
import 'package:lifeos/core/database/app_database.dart';

void main() {
  testWidgets('ready database and privacy navigation', (tester) async {
    final db = LifeOsDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await db.ready();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWith((ref) async => db),
          cryptoStateProvider.overrideWith((ref) async => CryptoState.uninitialized),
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
