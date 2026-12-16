/// Domain contracts must not depend on Flutter, Drift, filesystem paths,
/// advertising, platform APIs or SDKs. Repository implementations validate
/// and commit durable writes before returning success.

enum ThemePreference { system, light, dark, amoled }

enum LocalePreference { system, en, hi }

enum OnboardingState { notStarted, inProgress, completed, skipped }

/// User-selectable personal modules. Product infrastructure (settings,
/// backups, security, planner tools) must never be hidden behind entitlement.
enum PersonalModule {
  planner,
  habits,
  diary,
  mood,
  finance,
  goals,
  events,
  vault,
  water,
  sleep,
  lifeScore,
  insights,
  recap,
}

/// Non-sensitive app presentation/preferences only. Absence of a module key
/// means not configured, rather than fabricating an explicit user selection.
final class AppPreferences {
  AppPreferences({
    this.theme = ThemePreference.system,
    this.locale = LocalePreference.system,
    this.onboarding = OnboardingState.notStarted,
    Map<PersonalModule, bool> modules = const {},
  }) : modules = Map.unmodifiable(modules);

  final ThemePreference theme;
  final LocalePreference locale;
  final OnboardingState onboarding;
  final Map<PersonalModule, bool> modules;
}

abstract interface class PreferencesRepository {
  Future<AppPreferences> read();

  /// Emits committed snapshots when persisted preferences or selections change.
  Stream<AppPreferences> watch();

  /// Replace the complete preference snapshot transactionally. Callers must
  /// serialize read/modify/write commands and not reuse stale snapshots.
  Future<void> save(AppPreferences preferences);
}

/// Core identity value object. IDs must be generated as opaque stable values;
/// never derive them from titles, names, paths or other private data.
final class RecordId {
  RecordId(this.value) {
    if (value.isEmpty || value.length > 128 || value.trim() != value) {
      throw const FormatException('Invalid record identifier');
    }
  }

  final String value;

  @override
  bool operator ==(Object other) =>
      other is RecordId && other.value == value;

  @override
  int get hashCode => value.hashCode;
}

/// A local calendar day. Validation does not rely on normalization of invalid
/// DateTime inputs such as February 30 or month 13.
final class LocalDay {
  LocalDay(this.year, this.month, this.day) {
    final candidate = DateTime.utc(year, month, day);
    if (year < 1 ||
        year > 9999 ||
        candidate.year != year ||
        candidate.month != month ||
        candidate.day != day) {
      throw const FormatException('Invalid local calendar day');
    }
  }

  final int year;
  final int month;
  final int day;

  String get iso8601 =>
      '${year.toString().padLeft(4, '0')}-'
      '${month.toString().padLeft(2, '0')}-'
      '${day.toString().padLeft(2, '0')}';

  @override
  bool operator ==(Object other) =>
      other is LocalDay &&
      other.year == year &&
      other.month == month &&
      other.day == day;

  @override
  int get hashCode => Object.hash(year, month, day);
}

/// A bounded query window, to discourage unbounded history retrieval. Further
/// filtering and pagination constraints belong to the feature use case.
final class DayRange {
  DayRange(this.start, this.end) {
    if (end.iso8601.compareTo(start.iso8601) < 0) {
      throw const FormatException('Invalid day range');
    }
  }

  final LocalDay start;
  final LocalDay end;
}

/// Minimal source-owned summary contracts for reactive dashboard integration.
/// No private text, attachment or financial content crosses these read ports.
/// Future feature phases supply authenticated repository implementations.
final class DailyTaskSummary {
  DailyTaskSummary({
    required this.day,
    required this.scheduled,
    required this.completed,
  }) {
    if (scheduled < 0 || completed < 0 || completed > scheduled) {
      throw const FormatException('Invalid task summary');
    }
  }

  final LocalDay day;
  final int scheduled;
  final int completed;
}

final class DailyHabitSummary {
  DailyHabitSummary({
    required this.day,
    required this.applicable,
    required this.completed,
  }) {
    if (applicable < 0 || completed < 0 || completed > applicable) {
      throw const FormatException('Invalid habit summary');
    }
  }

  final LocalDay day;
  final int applicable;
  final int completed;
}

abstract interface class PlannerSummaryRepository {
  Stream<DailyTaskSummary> watchDay(LocalDay day);
}

abstract interface class HabitSummaryRepository {
  Stream<DailyHabitSummary> watchDay(LocalDay day);
}
