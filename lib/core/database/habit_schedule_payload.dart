import 'dart:convert';
import 'dart:typed_data';

import '../domain/habit_progress.dart';
import '../domain/repositories.dart';
import '../domain/scheduled_days.dart';
import '../errors/redacted_failure.dart';

/// Canonical v1 plaintext contract inside the authenticated schedule envelope.
/// Database callers must never persist the returned bytes without encryption.
abstract final class HabitSchedulePayload {
  static Uint8List encode({
    required RecordId habitId,
    required RecordId scheduleId,
    required int revision,
    required LocalDay effective,
    required ScheduledDays schedule,
    required HabitTarget target,
    required Set<LocalDay> restDays,
    required bool paused,
  }) {
    // New thresholds and observations share an exact integer range. A
    // larger at-least target could never be satisfied by a new observation.
    // Apply only on encoding: the decoder must preserve old valid history.
    if (revision <= 0 ||
        (target.target != null && target.target! > maxHabitObservedUnits) ||
        restDays.length > 366 ||
        restDays.any(
          (day) =>
              day.iso8601.compareTo(effective.iso8601) < 0 ||
              !schedule.includes(day),
        )) {
      throw const RedactedFailure(FailureCode.invalidInput);
    }
    final weekdays = schedule.weekdays.toList()..sort();
    final rests = restDays.map((day) => day.iso8601).toList()..sort();
    return Uint8List.fromList(
      utf8.encode(
        jsonEncode({
          'v': 1,
          'habit': habitId.value,
          'schedule': scheduleId.value,
          'revision': revision,
          'effective': effective.iso8601,
          'start': schedule.start.iso8601,
          'end': schedule.end?.iso8601,
          'frequency': schedule.frequency.name,
          'interval': schedule.interval,
          'weekdays': weekdays,
          'measure': target.measure.name,
          'target': target.target,
          'rest': rests,
          'paused': paused,
        }),
      ),
    );
  }

  /// Suitable for EncryptedHabitLogStore's decodeRule only after the stored
  /// envelope was opened with the matching schedule identity.
  static HabitDayRule? decodeRule({
    required Uint8List plaintext,
    required RecordId habitId,
    required RecordId scheduleId,
    required int revision,
    required String effectiveDay,
    required LocalDay day,
  }) {
    try {
      final map = jsonDecode(utf8.decode(plaintext));
      if (map is! Map<String, dynamic> ||
          map.length != 14 ||
          !map.containsKey('end') ||
          !map.containsKey('target') ||
          map['v'] is! int ||
          map['v'] != 1 ||
          map['habit'] != habitId.value ||
          map['schedule'] != scheduleId.value ||
          map['revision'] is! int ||
          map['revision'] != revision ||
          revision <= 0 ||
          map['effective'] != effectiveDay ||
          map['paused'] is! bool) {
        throw const FormatException();
      }
      final effective = _parseDay(effectiveDay);
      final weekdays = (map['weekdays'] as List<dynamic>).cast<int>();
      if (weekdays.length > 7 || weekdays.toSet().length != weekdays.length) {
        throw const FormatException();
      }
      final schedule = ScheduledDays(
        start: _parseDay(map['start'] as String),
        end: map['end'] == null ? null : _parseDay(map['end'] as String),
        frequency: RepeatFrequency.values.byName(map['frequency'] as String),
        interval: map['interval'] as int,
        weekdays: weekdays.toSet(),
      );
      final target = HabitTarget(
        HabitMeasure.values.byName(map['measure'] as String),
        target: map['target'] as int?,
      );
      final rawRest = map['rest'] as List<dynamic>;
      if (rawRest.length > 366) throw const FormatException();
      final rests = rawRest.map((item) => _parseDay(item as String)).toSet();
      if (rests.length != rawRest.length ||
          rests.any(
            (rest) =>
                rest.iso8601.compareTo(effective.iso8601) < 0 ||
                !schedule.includes(rest),
          )) {
        throw const FormatException();
      }
      if (map['paused'] == true ||
          day.iso8601.compareTo(effective.iso8601) < 0 ||
          !schedule.includes(day)) {
        return null;
      }
      return HabitDayRule(target, rest: rests.contains(day));
    } catch (_) {
      throw const RedactedFailure(FailureCode.corruptData);
    }
  }

  static LocalDay _parseDay(String value) {
    final parts = value.split('-');
    if (parts.length != 3) throw const FormatException();
    final date = LocalDay(
      int.parse(parts[0]),
      int.parse(parts[1]),
      int.parse(parts[2]),
    );
    if (value != date.iso8601) throw const FormatException();
    return date;
  }
}
