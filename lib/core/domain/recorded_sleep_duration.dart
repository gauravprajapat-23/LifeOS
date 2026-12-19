import 'repositories.dart';

enum SleepSessionKind { main, nap }

/// Timezone evidence captured by the recording layer for one specific instant.
/// Offsets are observations, not resolved from the phone's current timezone.
/// The importer/editor must resolve ambiguous wall times before construction.
final class RecordedSleepZone {
  RecordedSleepZone({
    required this.zoneId,
    required this.offsetSeconds,
  }) {
    if (zoneId.length > 128 ||
        _zoneSyntax.firstMatch(zoneId)?.end != zoneId.length ||
        offsetSeconds < -18 * 60 * 60 ||
        offsetSeconds > 18 * 60 * 60) {
      throw const FormatException('Invalid recorded sleep zone metadata');
    }
  }

  static final _zoneSyntax = RegExp(
    r'^[A-Za-z][A-Za-z0-9_+.-]*(/[A-Za-z0-9_+.-]+)*$',
  );

  final String zoneId;
  final int offsetSeconds;

  LocalDay _dayOf(DateTime utc) {
    final wall = utc.add(Duration(seconds: offsetSeconds));
    return LocalDay(wall.year, wall.month, wall.day);
  }

  bool _matches(RecordedSleepZone other) =>
      zoneId == other.zoneId && offsetSeconds == other.offsetSeconds;
}

final class RecordedSleepSession {
  RecordedSleepSession({
    required this.id,
    required this.startedUtc,
    required this.endedUtc,
    required this.startZone,
    required this.endZone,
    required this.kind,
  }) {
    if (!startedUtc.isUtc ||
        !endedUtc.isUtc ||
        !endedUtc.isAfter(startedUtc)) {
      throw const FormatException('Sleep requires ordered UTC instants');
    }
    recordedStartDay = startZone._dayOf(startedUtc);
    recordedWakeDay = endZone._dayOf(endedUtc);
  }

  final RecordId id;
  final DateTime startedUtc;
  final DateTime endedUtc;
  final RecordedSleepZone startZone;
  final RecordedSleepZone endZone;
  final SleepSessionKind kind;

  /// Always elapsed time, even if the clock moved forward or backward.
  Duration get duration => endedUtc.difference(startedUtc);

  late final LocalDay recordedStartDay;

  /// Attribute the whole session to the recorded wake day. For naps this
  /// likewise uses the local day of the end instant. No current zone lookup.
  late final LocalDay recordedWakeDay;

  bool _matches(RecordedSleepSession other) =>
      startedUtc == other.startedUtc &&
      endedUtc == other.endedUtc &&
      startZone._matches(other.startZone) &&
      endZone._matches(other.endZone) &&
      kind == other.kind;
}

/// These are sums of recorded intervals, not a diagnosis or a quality score.
final class SleepDayTotal {
  const SleepDayTotal._({
    required this.day,
    required this.main,
    required this.naps,
    required this.recordedCount,
  });

  final LocalDay day;
  final Duration? main;
  final Duration? naps;
  final int recordedCount;

  /// Null means no recorded interval attributed to this local date.
  Duration? get total => recordedCount == 0
      ? null
      : (main ?? Duration.zero) + (naps ?? Duration.zero);
}

final class SleepDayCoverageExceeded implements Exception {
  const SleepDayCoverageExceeded();

  @override
  String toString() => 'Sleep summary exceeds the bounded history limit';
}

/// Only supply a complete authenticated snapshot covering the selected wake
/// day and any overlapping UTC intervals. An incomplete or locked workspace
/// must not be passed as an empty list. Duplicate retries with the same ID
/// and payload are one session; overlapping distinct intervals need review
/// rather than counting the same minutes under both main sleep and naps.
SleepDayTotal summarizeRecordedSleepDay(
  LocalDay day,
  Iterable<RecordedSleepSession> committedSessions,
) {
  const maxEntries = 10000;
  final byId = <RecordId, RecordedSleepSession>{};
  var entries = 0;
  for (final session in committedSessions) {
    if (++entries > maxEntries) throw const SleepDayCoverageExceeded();
    final previous = byId[session.id];
    if (previous != null) {
      if (!previous._matches(session)) {
        throw const FormatException('Conflicting recorded sleep session');
      }
      continue;
    }
    byId[session.id] = session;
  }

  final ordered = byId.values.toList()
    ..sort((a, b) => a.startedUtc.compareTo(b.startedUtc));
  DateTime? previousEnd;
  Duration? main;
  Duration? naps;
  var recordedCount = 0;
  for (final session in ordered) {
    if (previousEnd != null && session.startedUtc.isBefore(previousEnd)) {
      throw const FormatException('Recorded sleep intervals overlap');
    }
    previousEnd = session.endedUtc;
    if (session.recordedWakeDay != day) continue;
    recordedCount++;
    switch (session.kind) {
      case SleepSessionKind.main:
        main = (main ?? Duration.zero) + session.duration;
        break;
      case SleepSessionKind.nap:
        naps = (naps ?? Duration.zero) + session.duration;
        break;
    }
  }
  return SleepDayTotal._(
    day: day,
    main: main,
    naps: naps,
    recordedCount: recordedCount,
  );
}
