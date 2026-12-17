import 'repositories.dart';
import 'scheduled_days.dart';

enum WaterUnit { millilitres, litres }

/// The upper bound is an input/storage guard, not a recommended intake.
const _maxEntryMl = 1000000;
const _maxExactInteger = 9007199254740991;

/// Private logs, quick amounts, bottle sizes and user-set goals use integer
/// millilitres. No binary-float conversions, rounding or built-in goal.
final class WaterAmount {
  WaterAmount.millilitres(this.millilitres) {
    if (millilitres < 1 || millilitres > _maxEntryMl) {
      throw const FormatException('Water amount out of range');
    }
  }

  /// Accept ASCII digits and a decimal point for litres. Localized UI must
  /// normalize decimal separators before calling. Fractions smaller than
  /// one millilitre are rejected rather than truncated.
  factory WaterAmount.parse(String input, WaterUnit unit) {
    final value = input.trim();
    switch (unit) {
      case WaterUnit.millilitres:
        if (!_fullMatch(_integerMl, value)) {
          throw const FormatException('Enter whole millilitres');
        }
        return WaterAmount.millilitres(int.parse(value));
      case WaterUnit.litres:
        final match = _decimalL.matchAsPrefix(value);
        if (match == null || match.end != value.length) {
          throw const FormatException('Enter litres to three decimal places');
        }
        final whole = int.parse(match.group(1)!);
        final fraction = int.parse((match.group(2) ?? '').padRight(3, '0'));
        return WaterAmount.millilitres(whole * 1000 + fraction);
    }
  }

  final int millilitres;

  String inUnit(WaterUnit unit) => formatWaterMillilitres(millilitres, unit);
}

final _integerMl = RegExp(r'^[0-9]{1,7}$');
final _decimalL = RegExp(r'^([0-9]{1,4})(?:\.([0-9]{1,3}))?$');

bool _fullMatch(RegExp pattern, String value) {
  final match = pattern.matchAsPrefix(value);
  return match != null && match.end == value.length;
}

/// Formats exact millilitres without losing any recorded digits. Entry
/// values round-trip through WaterAmount.parse; totals may exceed its bound.
String formatWaterMillilitres(int millilitres, WaterUnit unit) {
  if (millilitres < 0 || millilitres > _maxExactInteger) {
    throw const FormatException('Invalid water total');
  }
  if (unit == WaterUnit.millilitres) return millilitres.toString();
  final whole = millilitres ~/ 1000;
  final remainder = millilitres % 1000;
  if (remainder == 0) return whole.toString();
  final fraction = remainder.toString().padLeft(3, '0');
  final exact = fraction.replaceFirst(RegExp(r'0+$'), '');
  return '$whole.$exact';
}

final class WaterLogEntry {
  const WaterLogEntry({
    required this.id,
    required this.recordedDay,
    required this.amount,
  });

  final RecordId id;

  /// Persisted at logging time. Do not re-bucket history after a timezone
  /// change by converting an old timestamp into today's timezone.
  final LocalDay recordedDay;
  final WaterAmount amount;
}

final class WaterDaySummary {
  const WaterDaySummary._({
    required this.day,
    required this.logCount,
    required this.loggedMillilitres,
    required this.goalMillilitres,
  });

  final LocalDay day;
  final int logCount;

  /// Null means no log was recorded, not a verified zero intake.
  final int? loggedMillilitres;

  /// Null means the user has not provided a goal for this day.
  final int? goalMillilitres;

  bool? get goalReached {
    final intake = loggedMillilitres;
    final goal = goalMillilitres;
    return intake == null || goal == null ? null : intake >= goal;
  }

  int? get remainingMillilitres {
    final intake = loggedMillilitres;
    final goal = goalMillilitres;
    if (intake == null || goal == null) return null;
    return intake >= goal ? 0 : goal - intake;
  }
}

/// Builds ordered local-date history for a bounded existing calendar window.
/// Goals are passed explicitly for each applicable day, not retroactively
/// filled from current settings. An owner repository must supply a committed
/// snapshot containing each stable entry at most once; ambiguous duplicate
/// rows are rejected rather than inflating or silently hiding totals.
List<WaterDaySummary> summarizeWaterHistory({
  required DayRange window,
  required Iterable<WaterLogEntry> entries,
  required Map<LocalDay, WaterAmount> userGoals,
}) {
  final days = calendarDays(window).toList(growable: false);
  final allowed = days.map((day) => day.iso8601).toSet();
  final goals = <String, WaterAmount>{
    for (final item in userGoals.entries) item.key.iso8601: item.value,
  };
  final totals = <String, int>{};
  final counts = <String, int>{};
  final seen = <String>{};
  for (final entry in entries) {
    final day = entry.recordedDay.iso8601;
    if (!allowed.contains(day)) continue;
    if (!seen.add(entry.id.value)) {
      throw const FormatException('Duplicate water log');
    }
    final previous = totals[day] ?? 0;
    final amount = entry.amount.millilitres;
    if (amount > _maxExactInteger - previous) {
      throw const FormatException('Water total out of range');
    }
    totals[day] = previous + amount;
    counts[day] = (counts[day] ?? 0) + 1;
  }
  return List.unmodifiable([
    for (final day in days)
      WaterDaySummary._(
        day: day,
        logCount: counts[day.iso8601] ?? 0,
        loggedMillilitres: totals[day.iso8601],
        goalMillilitres: goals[day.iso8601]?.millilitres,
      ),
  ]);
}
