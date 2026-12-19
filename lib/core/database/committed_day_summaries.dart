import '../domain/habit_progress.dart';
import '../domain/repositories.dart';
import 'planner_schedule_store.dart';

/// Pure projection for the Planner summary port. The caller must supply one
/// complete, authenticated snapshot of the requested day, including all due
/// dates materialized by Planner's write/reconciliation path. A page of rows,
/// unavailable/locked storage, or an unmaterialized day is not an empty day.
/// This function performs no reads, writes, or implicit materialization.
DailyTaskSummary projectCommittedTaskDay(
  LocalDay day,
  Iterable<PlannerOccurrence> allScheduledOccurrences,
) {
  final tasks = <RecordId>{};
  final occurrences = <RecordId>{};
  var completed = 0;
  for (final occurrence in allScheduledOccurrences) {
    if (occurrence.day != day ||
        !tasks.add(occurrence.taskId) ||
        !occurrences.add(occurrence.id)) {
      throw const FormatException('Invalid planner day snapshot');
    }
    if (occurrence.isCompleted) completed++;
  }

  return DailyTaskSummary(
    day: day,
    scheduled: tasks.length,
    completed: completed,
  );
}

/// One habit's authenticated contribution for a day. Resolve its applicable
/// schedule even when no log exists. When a log does exist, use the original
/// schedule revision bound to that record, not the latest settings.
final class CommittedHabitDay {
  factory CommittedHabitDay.fromRule({
    required RecordId habitId,
    required LocalDay day,
    required LocalDay today,
    required HabitDayRule? rule,
    required int? observedUnits,
  }) {
    if (day.iso8601.compareTo(today.iso8601) > 0 ||
        (observedUnits != null && (rule == null || rule.rest))) {
      throw const FormatException('Invalid habit day snapshot');
    }
    final progress = summarizeHabitWindow(
      range: DayRange(day, day),
      today: today,
      ruleOn: (_) => rule,
      observations: {if (observedUnits != null) day: observedUnits},
    );
    return CommittedHabitDay._(
      habitId: habitId,
      day: day,
      applicable: progress.applicable == 1,
      completed: progress.completed == 1,
    );
  }

  const CommittedHabitDay._({
    required this.habitId,
    required this.day,
    required this.applicable,
    required this.completed,
  });

  final RecordId habitId;
  final LocalDay day;
  final bool applicable;
  final bool completed;
}

/// Pure projection for the Habits summary port. Pass the complete resolved
/// set, including scheduled habits with no log. Missing observations never
/// imply a measured zero; rest and unscheduled dates are neutral. The result
/// exposes only the day and counts, not habit IDs, notes, goals or values.
DailyHabitSummary projectCommittedHabitDay(
  LocalDay day,
  Iterable<CommittedHabitDay> allResolvedHabits,
) {
  final habits = <RecordId>{};
  var applicable = 0;
  var completed = 0;
  for (final contribution in allResolvedHabits) {
    if (contribution.day != day || !habits.add(contribution.habitId)) {
      throw const FormatException('Invalid habit summary snapshot');
    }
    if (contribution.applicable) applicable++;
    if (contribution.completed) completed++;
  }

  return DailyHabitSummary(
    day: day,
    applicable: applicable,
    completed: completed,
  );
}
