import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'package:lifeos/core/database/app_database.dart';
import 'package:lifeos/core/database/preferences_repository.dart';
import 'package:lifeos/core/domain/repositories.dart';
import 'package:lifeos/core/errors/redacted_failure.dart';
import 'package:lifeos/core/security/life_os_crypto_channel.dart';
import 'package:lifeos/core/security/record_envelope.dart';
import 'package:lifeos/core/security/record_identity.dart';
import 'package:lifeos/main.dart' as app;

// Deliberately not a host/widget test. Run only via the disposable-emulator
// preflight in tools/run_android_acceptance.py; never reset or upgrade a store.
const _disposable = bool.fromEnvironment('LIFEOS_DISPOSABLE_TEST_DEVICE');

Matcher _failure(FailureCode code) =>
    isA<RedactedFailure>().having((error) => error.code, 'code', code);

Future<void> _waitFor(WidgetTester tester, Finder finder) async {
  final deadline = DateTime.now().add(const Duration(seconds: 30));
  while (finder.evaluate().isEmpty && DateTime.now().isBefore(deadline)) {
    await tester.pump(const Duration(milliseconds: 200));
  }
  expect(finder, findsOneWidget);
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'fresh Android startup, persistence and real Keystore acceptance',
    (tester) async {
      // Fail before app startup or any key mutation if not explicitly authorized
      // for a freshly installed disposable Android test application.
      expect(
        Platform.isAndroid && _disposable,
        isTrue,
        reason: 'Use the disposable emulator runner.',
      );
      const crypto = LifeOsCryptoChannel();
      final support = await getApplicationSupportDirectory();
      for (final suffix in ['', '-wal', '-shm', '-journal']) {
        expect(
          await File(p.join(support.path, 'lifeos.sqlite$suffix')).exists(),
          isFalse,
          reason: 'An existing database must not be touched.',
        );
      }
      expect(await crypto.inspectState(), CryptoState.uninitialized);

      tester.binding.platformDispatcher.localeTestValue = const Locale(
        'en',
        'US',
      );
      addTearDown(tester.binding.platformDispatcher.clearLocaleTestValue);

      // Start the production application, using its actual providers and route
      // graph, not overrides. Startup must not initialize the device key.
      app.main();
      await _waitFor(tester, find.byKey(const Key('storage-ready')));
      await _waitFor(
        tester,
        find.text('Private key setup has not been performed.'),
      );
      expect(await crypto.inspectState(), CryptoState.uninitialized);
      final privacy = find.text('Storage and privacy information');
      final storageScroll = find.byType(Scrollable);
      await tester.scrollUntilVisible(privacy, 100, scrollable: storageScroll);
      await tester.pumpAndSettle();
      expect(privacy.hitTestable(), findsOneWidget);
      await tester.tap(privacy);
      await _waitFor(tester, find.text('Storage and privacy'));
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();

      // Verify the new public landing through the real setup and settings
      // routes. These writes are only preferences on the fresh emulator.
      final setup = find.text('Set up LifeOS');
      // The setup button precedes the privacy link in the same storage list.
      await tester.scrollUntilVisible(setup, -100, scrollable: storageScroll);
      await tester.pumpAndSettle();
      expect(setup.hitTestable(), findsOneWidget);
      await tester.tap(setup);
      final skip = find.text('Skip setup');
      await _waitFor(tester, skip);
      await tester.tap(skip);
      final home = find.byKey(const Key('lifeos-home'));
      await _waitFor(tester, home);

      final settings = find.text('Settings');
      await _waitFor(tester, settings);
      await tester.tap(settings);
      final save = find.text('Save');
      await _waitFor(tester, save);
      final planner = find.widgetWithText(SwitchListTile, 'Planner');
      await tester.scrollUntilVisible(planner, 140);
      expect(tester.widget<SwitchListTile>(planner).value, isFalse);
      await tester.tap(planner);
      await tester.ensureVisible(save);
      await tester.tap(save);
      await _waitFor(tester, home);
      await _waitFor(tester, find.text('1 selected in Settings.'));
      expect(await crypto.inspectState(), CryptoState.uninitialized);

      // Only synthetic fixture data, in a unique private staging directory. The
      // app's actual empty startup DB and its provider are not modified here.
      final fixture = await support.createTemp('lifeos-acceptance-');
      try {
        final file = File(p.join(fixture.path, 'fixture.sqlite'));
        final first = await LifeOsDatabase.open(file);
        try {
          await first.ready();
          expect(first.allTables.length, 36);
          final ledger = await first
              .customSelect('SELECT version FROM schema_migrations')
              .getSingle();
          expect(
            ledger.read<int>('version'),
            LifeOsDatabase.currentSchemaVersion,
          );
          final fk = await first
              .customSelect('PRAGMA foreign_keys')
              .getSingle();
          expect(fk.read<int>('foreign_keys'), 1);
          await DriftPreferencesRepository(first)
              .save(AppPreferences(theme: ThemePreference.dark));
          await expectLater(
            first.transaction(() async {
              await first.customStatement(
                'INSERT INTO accepted_mutations VALUES (?, ?)',
                ['acceptance-rollback', 1],
              );
              throw StateError('synthetic rollback');
            }),
            throwsStateError,
          );
          expect(
            await first.customSelect('SELECT * FROM accepted_mutations').get(),
            isEmpty,
          );
        } finally {
          await first.close();
        }
        final second = await LifeOsDatabase.open(file);
        try {
          await second.ready();
          expect(
            (await DriftPreferencesRepository(second).read()).theme,
            ThemePreference.dark,
          );
          expect(
            await second.customSelect('PRAGMA foreign_key_check').get(),
            isEmpty,
          );
          // Intentionally unsupported future-version marker, in fixture only.
          await second.customStatement('PRAGMA user_version = 2');
        } finally {
          await second.close();
        }
        final before = await file.readAsBytes();
        final unsupported = await LifeOsDatabase.open(file);
        try {
          await expectLater(
            unsupported.ready(),
            throwsA(
              isA<DatabaseOpenException>().having(
                (error) => error.failure,
                'failure',
                DatabaseFailure.unsupportedVersion,
              ),
            ),
          );
        } finally {
          await unsupported.close();
        }
        expect(await file.readAsBytes(), orderedEquals(before));
      } finally {
        // Only a unique directory created by this test; never clear app data.
        await fixture.delete(recursive: true);
      }

      final identity = RecordIdentity(
        namespace: 'acceptance',
        recordId: 'synthetic',
        field: 'payload',
      );
      final otherIdentity = RecordIdentity(
        namespace: 'acceptance',
        recordId: 'different',
        field: 'payload',
      );
      final payload = Uint8List.fromList([1, 3, 7, 9, 0, 255]);
      await expectLater(
        crypto.seal(identity, payload),
        throwsA(_failure(FailureCode.notInitialized)),
      );
      // Fresh-package runner + absent pre-start DB + uninitialized device key +
      // no user records written by this test. The generated key stays in this
      // disposable installation; no reset, deletion or recovery is attempted.
      await crypto.initializeFreshStore();
      expect(await crypto.inspectState(), CryptoState.ready);
      final first = await crypto.seal(identity, payload);
      final second = await crypto.seal(identity, payload);
      expect(first.length, payload.length + RecordEnvelope.overheadBytes);
      expect(
        first.sublist(
          RecordEnvelope.headerBytes,
          RecordEnvelope.headerBytes + RecordEnvelope.nonceBytes,
        ),
        isNot(
          orderedEquals(
            second.sublist(
              RecordEnvelope.headerBytes,
              RecordEnvelope.headerBytes + RecordEnvelope.nonceBytes,
            ),
          ),
        ),
      );
      expect(await crypto.open(identity, first), orderedEquals(payload));
      expect(
        await const LifeOsCryptoChannel().open(identity, second),
        orderedEquals(payload),
      );
      await expectLater(
        crypto.open(otherIdentity, first),
        throwsA(_failure(FailureCode.authenticationFailed)),
      );
      final tampered = Uint8List.fromList(first)..[first.length - 1] ^= 1;
      await expectLater(
        crypto.open(identity, tampered),
        throwsA(_failure(FailureCode.authenticationFailed)),
      );
      await expectLater(
        crypto.initializeFreshStore(),
        throwsA(_failure(FailureCode.alreadyInitialized)),
      );
      expect(await crypto.open(identity, first), orderedEquals(payload));
      expect(await crypto.inspectState(), CryptoState.ready);
    },
    timeout: const Timeout(Duration(minutes: 3)),
  );
}
