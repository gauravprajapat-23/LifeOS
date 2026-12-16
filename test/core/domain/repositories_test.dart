import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/core/domain/repositories.dart';

void main() {
  test('calendar day validates leap years and rejects normalized dates', () {
    final leapDay = LocalDay(2028, 2, 29);
    expect(leapDay.iso8601, '2028-02-29');
    expect(leapDay, LocalDay(2028, 2, 29));
    expect(() => LocalDay(2027, 2, 29), throwsFormatException);
    expect(() => LocalDay(2027, 13, 1), throwsFormatException);
    expect(() => LocalDay(2027, 1, 0), throwsFormatException);
    expect(() => LocalDay(0, 1, 1), throwsFormatException);
  });

  test('invalid ranges, identifiers and aggregate counts are rejected', () {
    final day = LocalDay(2027, 1, 2);
    expect(() => DayRange(day, LocalDay(2027, 1, 1)), throwsFormatException);
    expect(() => RecordId(''), throwsFormatException);
    expect(() => RecordId(' padded '), throwsFormatException);
    expect(
      () => DailyTaskSummary(day: day, scheduled: 1, completed: 2),
      throwsFormatException,
    );
    expect(
      () => DailyHabitSummary(day: day, applicable: -1, completed: 0),
      throwsFormatException,
    );
    expect(RecordId('opaque-id'), RecordId('opaque-id'));
  });

  test('preferences module selections are immutable snapshots', () {
    final original = {PersonalModule.planner: true};
    final preferences = AppPreferences(modules: original);
    original[PersonalModule.finance] = false;
    expect(preferences.modules, {PersonalModule.planner: true});
    expect(
      () => preferences.modules[PersonalModule.habits] = false,
      throwsUnsupportedError,
    );
  });
}
