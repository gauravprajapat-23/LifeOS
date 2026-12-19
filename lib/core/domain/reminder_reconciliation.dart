import '../errors/redacted_failure.dart';

const _maxNotificationId = 2147483647;
const _minutesPerDay = 24 * 60;

/// Allocate identifiers under the database write lock and persist this map
/// before scheduling. Never regenerate a saved identifier or release a
/// deleted record's reservation until its old OS registration is cancelled.
Map<String, int> allocateReminderIds({
  required Iterable<String> reminderIds,
  required Map<String, int> persisted,
  Set<int> reservedForCancellation = const {},
}) {
  final result = Map<String, int>.of(persisted);
  final occupied = persisted.values.toSet();
  if (occupied.length != persisted.length ||
      persisted.keys.any((key) => !_validKey(key)) ||
      occupied.any((id) => !_validId(id)) ||
      reservedForCancellation.any((id) => !_validId(id))) {
    throw const RedactedFailure(FailureCode.invalidInput);
  }
  occupied.addAll(reservedForCancellation);
  final requested = reminderIds.toSet().toList()..sort();
  for (final key in requested) {
    if (!_validKey(key)) {
      throw const RedactedFailure(FailureCode.invalidInput);
    }
    if (result.containsKey(key)) continue;
    if (occupied.length >= _maxNotificationId) {
      throw const RedactedFailure(FailureCode.invalidInput);
    }
    // Hash only opaque identifiers. The intermediate stays exactly
    // representable on Dart VM and JavaScript; collisions are probed.
    var candidate = 1;
    for (final unit in key.codeUnits) {
      candidate = (candidate * 131 + unit) % _maxNotificationId;
    }
    candidate += 1;
    while (!occupied.add(candidate)) {
      candidate = candidate == _maxNotificationId ? 1 : candidate + 1;
    }
    result[key] = candidate;
  }
  return Map.unmodifiable(result);
}

enum ReminderPrecision { inexact, exact }

/// Lower bound included and upper bound excluded. For an overnight window,
/// the quiet period crosses midnight. Equal endpoints mean no quiet period.
final class ReminderQuietHours {
  ReminderQuietHours(this.fromMinute, this.untilMinute) {
    if (!_validMinute(fromMinute) || !_validMinute(untilMinute)) {
      throw const RedactedFailure(FailureCode.invalidInput);
    }
  }

  final int fromMinute;
  final int untilMinute;

  bool contains(int minute) {
    if (!_validMinute(minute)) {
      throw const RedactedFailure(FailureCode.invalidInput);
    }
    if (fromMinute == untilMinute) return false;
    if (fromMinute < untilMinute) {
      return minute >= fromMinute && minute < untilMinute;
    }
    return minute >= fromMinute || minute < untilMinute;
  }
}

/// An already-resolved future candidate for an opted-in reminder. The owner
/// resolves timezone/DST semantics and provides the resulting wall-clock
/// minute in the quiet-hours policy's timezone. This type has no user text.
final class DesiredReminder {
  DesiredReminder({
    required this.notificationId,
    required this.revision,
    required this.fireAtEpochMs,
    required this.localMinute,
    required this.enabled,
    this.exactRequested = false,
  }) {
    if (!_validId(notificationId) ||
        revision < 1 ||
        fireAtEpochMs < 1 ||
        !_validMinute(localMinute)) {
      throw const RedactedFailure(FailureCode.invalidInput);
    }
  }

  final int notificationId;
  final int revision;
  final int fireAtEpochMs;
  final int localMinute;
  final bool enabled;
  final bool exactRequested;
}

/// Registration metadata only, for alarms owned by LifeOS. The driver
/// renders generic notification copy, never names or protected fields.
final class ReminderRegistration {
  ReminderRegistration({
    required this.notificationId,
    required this.revision,
    required this.fireAtEpochMs,
    required this.platformEpoch,
    required this.precision,
  }) {
    if (!_validId(notificationId) ||
        revision < 1 ||
        fireAtEpochMs < 1 ||
        platformEpoch < 0) {
      throw const RedactedFailure(FailureCode.invalidInput);
    }
  }

  final int notificationId;
  final int revision;
  final int fireAtEpochMs;
  final int platformEpoch;
  final ReminderPrecision precision;

  bool _matches(ReminderRegistration other) =>
      notificationId == other.notificationId &&
      revision == other.revision &&
      fireAtEpochMs == other.fireAtEpochMs &&
      platformEpoch == other.platformEpoch &&
      precision == other.precision;
}

final class ReminderPlan {
  ReminderPlan._({
    required this.snapshotGeneration,
    required this.platformEpoch,
    required List<int> cancel,
    required List<ReminderRegistration> replace,
  }) : cancel = List.unmodifiable(cancel),
       replace = List.unmodifiable(replace);

  final int snapshotGeneration;
  final int platformEpoch;

  /// Cancel only LifeOS-owned alarms; never use an application-wide sweep.
  final List<int> cancel;

  /// Replace, not append, using the same stable ID. Drivers must serialize
  /// these changes and retry safely across process death.
  final List<ReminderRegistration> replace;

  /// Recheck before each OS operation and its durable acknowledgement.
  /// If false, stop consuming this plan and reconcile fresh state.
  bool permitsApply({
    required int currentGeneration,
    required int currentPlatformEpoch,
  }) =>
      snapshotGeneration == currentGeneration &&
      platformEpoch == currentPlatformEpoch;
}

/// Builds the difference between the desired snapshot and registrations.
/// The repositories must preserve every previously owned ID in durable
/// inventory (including cancellation tombstones). Reboot/timezone/capability
/// changes advance an epoch and provide fresh UTC/local-minute resolutions.
ReminderPlan reconcileReminders({
  required int nowEpochMs,
  required int snapshotGeneration,
  required int platformEpoch,
  required bool notificationsGranted,
  required bool exactAlarmsGranted,
  required Iterable<DesiredReminder> desired,
  required Iterable<ReminderRegistration> owned,
  ReminderQuietHours? quietHours,
  int retainScheduledLatenessMs = 0,
}) {
  if (nowEpochMs < 0 ||
      snapshotGeneration < 0 ||
      platformEpoch < 0 ||
      retainScheduledLatenessMs < 0) {
    throw const RedactedFailure(FailureCode.invalidInput);
  }
  final current = <int, ReminderRegistration>{};
  for (final item in owned) {
    if (current.containsKey(item.notificationId)) {
      throw const RedactedFailure(FailureCode.invalidInput);
    }
    current[item.notificationId] = item;
  }

  final seen = <int>{};
  final eligible = <int>{};
  final replace = <ReminderRegistration>[];
  for (final item in desired) {
    final id = item.notificationId;
    if (!seen.add(id)) {
      throw const RedactedFailure(FailureCode.invalidInput);
    }
    if (!notificationsGranted ||
        !item.enabled ||
        (quietHours?.contains(item.localMinute) ?? false)) {
      continue;
    }
    final next = ReminderRegistration(
      notificationId: id,
      revision: item.revision,
      fireAtEpochMs: item.fireAtEpochMs,
      platformEpoch: platformEpoch,
      precision: item.exactRequested && exactAlarmsGranted
          ? ReminderPrecision.exact
          : ReminderPrecision.inexact,
    );
    final previous = current[id];
    final same = previous?._matches(next) ?? false;
    if (item.fireAtEpochMs <= nowEpochMs) {
      // Retain an already-registered inexact delivery inside the configured
      // grace; never schedule a catch-up alarm for an elapsed candidate.
      if (same &&
          nowEpochMs - item.fireAtEpochMs <= retainScheduledLatenessMs) {
        eligible.add(id);
      }
      continue;
    }
    eligible.add(id);
    if (!same) {
      replace.add(next);
    }
  }

  final cancel = current.keys.where((id) => !eligible.contains(id)).toList()
    ..sort();
  replace.sort((a, b) => a.notificationId.compareTo(b.notificationId));
  return ReminderPlan._(
    snapshotGeneration: snapshotGeneration,
    platformEpoch: platformEpoch,
    cancel: cancel,
    replace: replace,
  );
}

/// Reject a stale/early callback. The caller supplies a bounded late-delivery
/// policy, rechecks live permission, opt-in and quiet hours, and records an
/// accepted delivery transactionally before posting any generic copy.
bool matchesReminderCallback({
  required ReminderRegistration callback,
  required ReminderRegistration current,
  required int nowEpochMs,
  required int maximumLatenessMs,
}) {
  if (nowEpochMs < 0 || maximumLatenessMs < 0) {
    throw const RedactedFailure(FailureCode.invalidInput);
  }
  final lateness = nowEpochMs - current.fireAtEpochMs;
  return callback._matches(current) &&
      lateness >= 0 &&
      lateness <= maximumLatenessMs;
}

final _keyPattern = RegExp(r'^[A-Za-z0-9_.:-]+$');

bool _validKey(String key) {
  if (key.isEmpty || key.length > 128) return false;
  final match = _keyPattern.matchAsPrefix(key);
  return match != null && match.end == key.length;
}

bool _validId(int id) => id >= 1 && id <= _maxNotificationId;

bool _validMinute(int minute) => minute >= 0 && minute < _minutesPerDay;
