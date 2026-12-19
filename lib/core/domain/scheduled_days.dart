import 'repositories.dart';

DateTime _utcDay(LocalDay day) => DateTime.utc(day.year, day.month, day.day);

LocalDay _localDay(DateTime day) => LocalDay(day.year, day.month, day.day);

/// Enumerate calendar days in a bounded, inclusive query. UTC is used only
/// for calendar arithmetic, never as the persisted timestamp or user's zone.
Iterable<LocalDay> calendarDays(DayRange range) sync* {
  final first = _utcDay(range.start);
  final count = _utcDay(range.end).difference(first).inDays + 1;
  if (count > 3660) {
    throw const FormatException('Calendar query exceeds 3660 days');
  }
  for (var offset = 0; offset < count; offset++) {
    yield _localDay(first.add(Duration(days: offset)));
  }
}

enum RepeatFrequency { daily, weekly, monthly }

/// One schedule revision. The storage layer retains historical revisions,
/// chooses the revision effective on each local date, and owns deduplication.
final class ScheduledDays {
  ScheduledDays({
    required this.start,
    required this.frequency,
    this.interval = 1,
    Set<int> weekdays = const {},
    this.end,
  }) : weekdays = Set.unmodifiable(weekdays) {
    if (interval < 1 ||
        interval > 366 ||
        (end != null && _utcDay(end!).isBefore(_utcDay(start))) ||
        weekdays.any(
          (value) => value < DateTime.monday || value > DateTime.sunday,
        ) ||
        (frequency != RepeatFrequency.weekly && weekdays.isNotEmpty)) {
      throw const FormatException('Invalid repeat schedule');
    }
  }

  final LocalDay start;
  final RepeatFrequency frequency;
  final int interval;
  final Set<int> weekdays;
  final LocalDay? end;

  bool includes(LocalDay day) {
    final anchor = _utcDay(start);
    final candidate = _utcDay(day);
    if (candidate.isBefore(anchor) ||
        (end != null && candidate.isAfter(_utcDay(end!)))) {
      return false;
    }
    return switch (frequency) {
      RepeatFrequency.daily =>
        candidate.difference(anchor).inDays % interval == 0,
      RepeatFrequency.weekly => _includesWeekday(anchor, candidate),
      // A nonexistent date (e.g. February 31) is skipped, never rolled into
      // another month. The editor must disclose this rule before saving.
      RepeatFrequency.monthly =>
        day.day == start.day &&
            ((day.year - start.year) * 12 + day.month - start.month) %
                    interval ==
                0,
    };
  }

  bool _includesWeekday(DateTime anchor, DateTime candidate) {
    final elapsed = candidate.difference(anchor).inDays;
    final weekOffset = (elapsed + anchor.weekday - DateTime.monday) ~/ 7;
    final selected = weekdays.isEmpty
        ? candidate.weekday == anchor.weekday
        : weekdays.contains(candidate.weekday);
    return selected && weekOffset % interval == 0;
  }

  Iterable<LocalDay> between(DayRange range) =>
      calendarDays(range).where(includes);
}

/// The database already scopes occurrence identity by task ID. Key the date,
/// not the revision, so re-generating the same day cannot duplicate history.
String plannerOccurrenceKey(LocalDay day) => day.iso8601;
