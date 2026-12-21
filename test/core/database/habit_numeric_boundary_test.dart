import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/core/database/app_database.dart';
import 'package:lifeos/core/database/encrypted_habit_log_store.dart';
import 'package:lifeos/core/database/encrypted_title_store.dart';
import 'package:lifeos/core/database/habit_quick_log_action.dart';
import 'package:lifeos/core/database/habit_schedule_payload.dart';
import 'package:lifeos/core/domain/habit_progress.dart';
import 'package:lifeos/core/domain/repositories.dart';
import 'package:lifeos/core/domain/scheduled_days.dart';
import 'package:lifeos/core/errors/redacted_failure.dart';
import 'package:lifeos/core/security/life_os_crypto_channel.dart';
import 'package:lifeos/core/security/record_envelope.dart';
import 'package:lifeos/core/security/record_identity.dart';

void main() {
  const max = 9007199254740991;
  final day = LocalDay(2026, 1, 15);
  final habitId = RecordId('fixture-habit');
  final scheduleId = RecordId('fixture-schedule');
  final logId = RecordId('fixture-log');
  final lease = _FixtureLease();
  DateTime clock() => DateTime(2026, 1, 16, 12);
  late LifeOsDatabase db;
  late _FixtureCrypto crypto;
  late EncryptedHabitLogStore store;

  setUp(() async {
    db = LifeOsDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await db.ready();
    crypto = _FixtureCrypto();
    store = EncryptedHabitLogStore(
      database: db,
      crypto: crypto,
      clock: clock,
      decodeRule: HabitSchedulePayload.decodeRule,
    );
    await db.customStatement(
      'INSERT INTO habits (id, encrypted_payload, created_at_ms, '
      'updated_at_ms) VALUES (?, ?, 1, 1)',
      [
        habitId.value,
        Uint8List.fromList([1]),
      ],
    );
    final schedule = await crypto.seal(
      RecordIdentity(
        namespace: 'habit_schedule_revisions',
        recordId: scheduleId.value,
        field: 'encrypted_payload',
      ),
      HabitSchedulePayload.encode(
        habitId: habitId,
        scheduleId: scheduleId,
        revision: 1,
        effective: day,
        schedule: ScheduledDays(start: day, frequency: RepeatFrequency.daily),
        target: HabitTarget(HabitMeasure.atLeast, target: 1),
        restDays: {},
        paused: false,
      ),
    );
    await db.customStatement(
      'INSERT INTO habit_schedule_revisions (id, habit_id, revision, '
      'effective_local_date, encrypted_payload, created_at_ms, updated_at_ms) '
      'VALUES (?, ?, 1, ?, ?, 1, 1)',
      [scheduleId.value, habitId.value, day.iso8601, schedule],
    );
  });

  test('quick log rejects max+1 then accepts corrected exact max', () async {
    final action = HabitQuickLogAction(
      database: db,
      crypto: crypto,
      clock: clock,
    );
    final attempt = (await action.prepare(
      lease,
      newLogId: logId,
      habitId: habitId,
      day: day,
    ))!;
    expect(
      await attempt.submit(max + 1),
      HabitQuickLogResult.invalidObservation,
    );
    expect(await store.read(lease, habitId: habitId, day: day), isNull);
    expect(await attempt.submit(max), HabitQuickLogResult.saved);
    expect(
      (await store.read(lease, habitId: habitId, day: day))?.observedUnits,
      max,
    );
  });

  test('direct habit log insert enforces the same exact bound', () async {
    Future<HabitLogSnapshot> insert(int value) => store.create(
      lease,
      id: logId,
      habitId: habitId,
      day: day,
      observedUnits: value,
    );
    await expectLater(
      insert(max + 1),
      throwsA(
        isA<RedactedFailure>().having(
          (failure) => failure.code,
          'code',
          FailureCode.invalidInput,
        ),
      ),
    );
    expect(await store.read(lease, habitId: habitId, day: day), isNull);
    expect((await insert(max)).observedUnits, max);
    expect((await insert(max)).observedUnits, max);
  });
}

final class _FixtureLease implements PrivateAccessLease {
  @override
  void requireActive() {}
}

/// Test-only structural envelope with the clear fixture held in memory.
/// This never represents native encryption or Android device verification.
final class _FixtureCrypto implements RecordCrypto {
  final _payloads = <String, Uint8List>{};
  String _key(RecordIdentity id) => id.toChannelArguments().toString();

  @override
  Future<CryptoState> inspectState() async => CryptoState.ready;

  @override
  Future<void> initializeFreshStore() async {}

  @override
  Future<Uint8List> seal(RecordIdentity id, Uint8List bytes) async {
    _payloads[_key(id)] = Uint8List.fromList(bytes);
    final envelope = Uint8List(bytes.length + RecordEnvelope.overheadBytes);
    envelope.setRange(0, 9, [0x4c, 0x4f, 0x53, 0x45, 1, 0, 0, 0, 1]);
    return envelope;
  }

  @override
  Future<Uint8List> open(RecordIdentity id, Uint8List envelope) async =>
      Uint8List.fromList(_payloads[_key(id)]!);
}
