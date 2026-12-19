import 'repositories.dart';

/// Canonical smallest units for this manual numeric-goal slice. Money goals
/// must use the finance ledger's separate, currency-aware contract.
enum GoalUnit { count, seconds, meters, grams, milliliters }

final class GoalQuantity {
  GoalQuantity({required this.unit, required this.amount}) {
    if (amount <= 0 || amount > maxAmount) {
      throw const FormatException('Invalid goal quantity');
    }
  }

  // Keep quantities exact even if serialized through a JavaScript bridge.
  static const maxAmount = 9007199254740991;
  final GoalUnit unit;
  final int amount;
}

final class NumericGoalTarget {
  NumericGoalTarget({
    required this.id,
    required this.quantity,
    required this.startDay,
    this.deadline,
  }) {
    if (deadline != null &&
        deadline!.iso8601.compareTo(startDay.iso8601) < 0) {
      throw const FormatException('Goal deadline precedes start');
    }
  }

  final RecordId id;
  final GoalQuantity quantity;
  final LocalDay startDay;

  /// Inclusive local deadline. Later activity may still reach the target, but
  /// it cannot retrospectively satisfy this deadline.
  final LocalDay? deadline;
}

/// One actual positive contribution, manual or from a verified source.
final class GoalContribution {
  const GoalContribution({
    required this.goalId,
    required this.sourceActionId,
    required this.day,
    required this.quantity,
  });

  final RecordId goalId;
  final RecordId sourceActionId;
  final LocalDay day;
  final GoalQuantity quantity;
}

enum GoalProgressState {
  notStarted,
  noRecordedProgress,
  inProgress,
  overdue,
  reached,
  reachedLate,
}

final class NumericGoalProgress {
  const NumericGoalProgress._({
    required this.asOf,
    required this.target,
    required this.recorded,
    required this.recordedContributionCount,
    required this.state,
    required this.reachedOn,
  });

  final LocalDay asOf;
  final GoalQuantity target;

  /// Null means no eligible observation, not an observed zero.
  final GoalQuantity? recorded;
  final int recordedContributionCount;
  final GoalProgressState state;
  final LocalDay? reachedOn;
}

final class GoalProgressCoverageExceeded implements Exception {
  const GoalProgressCoverageExceeded();

  @override
  String toString() => 'Goal progress exceeds the bounded history limit';
}

/// Reduce a complete committed contribution history through [asOf], an
/// inclusive local day. A caller must not provide a truncated search page or
/// use an empty iterable for locked, unavailable or incomplete storage.
/// Exact source-action retries count once; mismatched repeats are invalid.
///
/// This is not an event creator, financial importer or celebration trigger.
/// Any linking, archived-goal policy or authorization belongs to storage.
NumericGoalProgress reduceNumericGoalProgress({
  required NumericGoalTarget goal,
  required LocalDay asOf,
  required Iterable<GoalContribution> committedContributions,
}) {
  const maxEntries = 10000;
  final seen = <RecordId, GoalContribution>{};
  final eligible = <GoalContribution>[];
  final start = goal.startDay.iso8601;
  final cutoff = asOf.iso8601;
  final due = goal.deadline?.iso8601;
  var count = 0;
  for (final row in committedContributions) {
    if (++count > maxEntries) throw const GoalProgressCoverageExceeded();
    if (row.goalId != goal.id ||
        row.quantity.unit != goal.quantity.unit ||
        row.day.iso8601.compareTo(start) < 0) {
      throw const FormatException('Contribution does not match goal');
    }
    final earlier = seen[row.sourceActionId];
    if (earlier != null) {
      if (earlier.day != row.day ||
          earlier.quantity.amount != row.quantity.amount) {
        throw const FormatException('Conflicting goal contribution');
      }
      continue;
    }
    seen[row.sourceActionId] = row;
    if (row.day.iso8601.compareTo(cutoff) <= 0) eligible.add(row);
  }
  eligible.sort((a, b) => a.day.iso8601.compareTo(b.day.iso8601));

  var total = 0;
  LocalDay? reachedOn;
  for (final row in eligible) {
    if (row.quantity.amount > GoalQuantity.maxAmount - total) {
      throw const FormatException('Goal progress exceeds exact quantity limit');
    }
    total += row.quantity.amount;
    if (reachedOn == null && total >= goal.quantity.amount) reachedOn = row.day;
  }

  final GoalProgressState state;
  if (cutoff.compareTo(start) < 0) {
    state = GoalProgressState.notStarted;
  } else if (reachedOn != null) {
    state = due != null && reachedOn.iso8601.compareTo(due) > 0
        ? GoalProgressState.reachedLate
        : GoalProgressState.reached;
  } else if (due != null && cutoff.compareTo(due) > 0) {
    state = GoalProgressState.overdue;
  } else {
    state = eligible.isEmpty
        ? GoalProgressState.noRecordedProgress
        : GoalProgressState.inProgress;
  }

  return NumericGoalProgress._(
    asOf: asOf,
    target: goal.quantity,
    recorded: eligible.isEmpty
        ? null
        : GoalQuantity(unit: goal.quantity.unit, amount: total),
    recordedContributionCount: eligible.length,
    state: state,
    reachedOn: reachedOn,
  );
}
