import 'repositories.dart';
import 'scheduled_days.dart';

/// Maximum observed numeric units accepted for new habit logs.
const maxHabitObservedUnits = 9007199254740991;

enum HabitMeasure { binary, atLeast, atMost }

/// Counts use integer smallest units for exact threshold comparisons.
/// Missing observations are never interpreted as a measured zero.
final class HabitTarget {
  HabitTarget(this.measure, {this.target}) {
    final amount = target;
    if ((measure == HabitMeasure.binary && amount != null) ||
        (measure != HabitMeasure.binary && (amount == null || amount < 0)) ||
        (measure == HabitMeasure.atLeast && amount == 0)) {
      throw const FormatException('Invalid habit target');
    }
  }

  final HabitMeasure measure;
  final int? target;

  bool metBy(int? observed) {
    if (observed == null) return false;
    if (observed < 0 || (measure == HabitMeasure.binary && observed > 1)) {
      throw const FormatException('Invalid habit observation');
    }
    return switch (measure) {
      HabitMeasure.binary => observed == 1,
      HabitMeasure.atLeast => observed >= target!,
      HabitMeasure.atMost => observed <= target!,
    };
  }
}

final class HabitDayRule {
  const HabitDayRule(this.target, {this.rest = false});

  final HabitTarget target;
  final bool rest;
}

final class HabitProgress {
  const HabitProgress({
    required this.completed,
    required this.missed,
    required this.openToday,
    required this.currentStreak,
    required this.longestStreak,
  });

  final int completed;
  final int missed;
  final int openToday;
  final int currentStreak;
  final int longestStreak;

  int get applicable => completed + missed + openToday;

  /// Open current-day entries do not lower the rate until the day closes
  /// unless explicitly recorded. Return null when no days can be evaluated.
  double? get completionRate {
    final eligible = completed + missed;
    return eligible == 0 ? null : completed / eligible;
  }
}

/// Scope is the caller's history range; a lifetime streak requires the whole
/// relevant history. The rule callback must use the effective revision for
/// each date and return null on unscheduled, paused or archived dates.
HabitProgress summarizeHabitWindow({
  required DayRange range,
  required LocalDay today,
  required HabitDayRule? Function(LocalDay) ruleOn,
  required Map<LocalDay, int> observations,
}) {
  var completed = 0;
  var missed = 0;
  var openToday = 0;
  var current = 0;
  var longest = 0;
  for (final day in calendarDays(range)) {
    if (day.iso8601.compareTo(today.iso8601) > 0) break;
    final rule = ruleOn(day);
    if (rule == null || rule.rest) continue;
    final observed = observations[day];
    if (rule.target.metBy(observed)) {
      completed++;
      current++;
      if (current > longest) longest = current;
    } else if (day == today && observed == null) {
      openToday++;
    } else {
      missed++;
      current = 0;
    }
  }
  return HabitProgress(
    completed: completed,
    missed: missed,
    openToday: openToday,
    currentStreak: current,
    longestStreak: longest,
  );
}
