import '../../core/domain/recorded_sleep_duration.dart';
import '../../core/domain/repositories.dart';

/// An explicitly offset manual entry. The wall clock and the supplied numeric
/// offset determine one instant, even during a repeated daylight-saving hour.
/// No device or named timezone is inferred from the typed date.
final class ManualSleepEndpoint {
  const ManualSleepEndpoint._(this.utc, this.zone);

  static final _syntax = RegExp(
    r'^([0-9]{4})-([0-9]{2})-([0-9]{2}) ([0-9]{2}):([0-9]{2}) ([+-])([0-9]{2}):([0-9]{2})$',
  );

  final DateTime utc;
  final RecordedSleepZone zone;

  static ManualSleepEndpoint parse(String value) {
    final text = value.trim();
    final match = _syntax.matchAsPrefix(text);
    if (match == null || match.end != text.length) {
      throw const FormatException('Invalid sleep date, time or UTC offset');
    }
    int part(int index) => int.parse(match.group(index)!);
    final day = LocalDay(part(1), part(2), part(3));
    final wallHour = part(4);
    final wallMinute = part(5);
    final sign = match.group(6)!;
    final offsetHour = part(7);
    final offsetMinute = part(8);
    if (wallHour > 23 ||
        wallMinute > 59 ||
        offsetHour > 18 ||
        offsetMinute > 59 ||
        (offsetHour == 18 && offsetMinute != 0) ||
        (sign == '-' && offsetHour == 0 && offsetMinute == 0)) {
      throw const FormatException('Invalid sleep date, time or UTC offset');
    }
    final offset = (sign == '-' ? -1 : 1) * (offsetHour * 60 + offsetMinute);
    final wall = DateTime.utc(
      day.year,
      day.month,
      day.day,
      wallHour,
      wallMinute,
    );
    // UTC±HHmm is a fixed-offset label matching the existing zone syntax,
    // not an assertion of a named area's DST rules.
    final zone = RecordedSleepZone(
      zoneId: offset == 0
          ? 'UTC'
          : 'UTC$sign${match.group(7)}${match.group(8)}',
      offsetSeconds: offset * 60,
    );
    return ManualSleepEndpoint._(
      wall.subtract(Duration(minutes: offset)),
      zone,
    );
  }
}
