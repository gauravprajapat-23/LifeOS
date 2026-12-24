import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/core/database/habit_schedule_payload.dart';
import 'package:lifeos/core/domain/habit_progress.dart';
import 'package:lifeos/core/domain/repositories.dart';
import 'package:lifeos/core/domain/scheduled_days.dart';
import 'package:lifeos/core/errors/redacted_failure.dart';

void main() {
  final habit = RecordId('fixture-habit');
  final schedule = RecordId('fixture-schedule');
  final day = LocalDay(2026, 1, 15);

  Uint8List encode(HabitMeasure measure, int amount) =>
      HabitSchedulePayload.encode(
        habitId: habit,
        scheduleId: schedule,
        revision: 1,
        effective: day,
        schedule: ScheduledDays(start: day, frequency: RepeatFrequency.daily),
        target: HabitTarget(measure, target: amount),
        restDays: {},
        paused: false,
      );

  HabitDayRule? decode(Uint8List bytes) => HabitSchedulePayload.decodeRule(
    plaintext: bytes,
    habitId: habit,
    scheduleId: schedule,
    revision: 1,
    effectiveDay: day.iso8601,
    day: day,
  );

  for (final measure in [HabitMeasure.atLeast, HabitMeasure.atMost]) {
    test('new numeric schedule rejects max+1: ${measure.name}', () {
      expect(
        () => encode(measure, maxHabitObservedUnits + 1),
        throwsA(
          isA<RedactedFailure>().having(
            (failure) => failure.code,
            'code',
            FailureCode.invalidInput,
          ),
        ),
      );
    });

    test('exact max target round-trips: ${measure.name}', () {
      final bytes = encode(measure, maxHabitObservedUnits);
      final rule = decode(bytes)!;
      expect(rule.target.target, maxHabitObservedUnits);
      expect(rule.target.metBy(maxHabitObservedUnits), isTrue);
      expect(rule.target.measure, measure);
    });

    test('legacy authenticated schedule remains readable: ${measure.name}', () {
      // Construct the old plaintext contract without the new-write encoder.
      // A legitimate pre-bound historical revision is not corrupted or lost.
      final legacy =
          jsonDecode(utf8.decode(encode(measure, 1))) as Map<String, dynamic>;
      legacy['target'] = maxHabitObservedUnits + 1;
      final bytes = Uint8List.fromList(utf8.encode(jsonEncode(legacy)));
      final rule = decode(bytes)!;
      expect(rule.target.target, maxHabitObservedUnits + 1);
      expect(rule.target.measure, measure);
    });
  }
}
