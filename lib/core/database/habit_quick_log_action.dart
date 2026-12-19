import 'dart:typed_data';

import 'package:drift/drift.dart';

import '../domain/habit_progress.dart';
import '../domain/repositories.dart';
import '../errors/redacted_failure.dart';
import '../security/life_os_crypto_channel.dart';
import '../security/record_envelope.dart';
import '../security/record_identity.dart';
import 'app_database.dart';
import 'encrypted_habit_log_store.dart';
import 'encrypted_title_store.dart';
import 'habit_schedule_payload.dart';

enum HabitQuickLogResult {
  saved,
  missingObservation,
  invalidObservation,
  reloadRequired,
  accessLost,
  savedWhileLocked,
  outcomeNeedsReload,
}

/// Source-only quick-log action: this binds the selected day's authenticated
/// schedule revision to the write rendered by a future screen. The same
/// database owns the outer transaction and the encrypted log's savepoint.
final class HabitQuickLogAction {
  HabitQuickLogAction({
    required LifeOsDatabase database,
    required RecordCrypto crypto,
    DateTime Function()? clock,
  }) : _db = database,
       _crypto = crypto,
       _clock = clock ?? DateTime.now,
       _logs = EncryptedHabitLogStore(
         database: database,
         crypto: crypto,
         clock: clock,
         decodeRule: HabitSchedulePayload.decodeRule,
       );

  final LifeOsDatabase _db;
  final RecordCrypto _crypto;
  final DateTime Function() _clock;
  final EncryptedHabitLogStore _logs;

  /// Missing, paused, rest, or already logged days do not open a new form.
  /// The caller supplies the one opaque log ID and keeps it until confirmed.
  Future<HabitQuickLogAttempt?> prepare(
    PrivateAccessLease lease, {
    required RecordId newLogId,
    required RecordId habitId,
    required LocalDay day,
  }) async {
    lease.requireActive();
    final now = _clock().toLocal();
    final today = LocalDay(now.year, now.month, now.day);
    if (day.iso8601.compareTo(today.iso8601) > 0) {
      throw const RedactedFailure(FailureCode.invalidInput);
    }
    try {
      final prepared = await _db.transaction<HabitQuickLogAttempt?>(() async {
        final previous = await _logs.read(lease, habitId: habitId, day: day);
        lease.requireActive();
        if (previous != null) return null;
        final current = await _readRule(lease, habitId, day);
        lease.requireActive();
        if (current == null) return null;
        return HabitQuickLogAttempt._(
          action: this,
          lease: lease,
          logId: newLogId,
          habitId: habitId,
          day: day,
          scheduleId: current.scheduleId,
          scheduleRevision: current.revision,
          target: current.target,
        );
      });
      lease.requireActive();
      return prepared;
    } on RedactedFailure {
      rethrow;
    } catch (_) {
      throw const RedactedFailure(FailureCode.ioFailure);
    }
  }

  Future<({RecordId scheduleId, int revision, HabitTarget target})?> _readRule(
    PrivateAccessLease lease,
    RecordId habitId,
    LocalDay day,
  ) async {
    lease.requireActive();
    final row = await _db
        .customSelect(
          'SELECT id, revision, effective_local_date, encrypted_payload '
          'FROM habit_schedule_revisions WHERE habit_id = ? '
          'AND effective_local_date <= ? '
          'ORDER BY effective_local_date DESC, revision DESC LIMIT 1',
          variables: [
            Variable<String>(habitId.value),
            Variable<String>(day.iso8601),
          ],
        )
        .getSingleOrNull();
    lease.requireActive();
    if (row == null) return null;
    final scheduleId = RecordId(row.read<String>('id'));
    final revision = row.read<int>('revision');
    final envelope = row.read<Uint8List>('encrypted_payload');
    RecordEnvelope.validate(envelope);
    final clear = await _crypto.open(
      RecordIdentity(
        namespace: 'habit_schedule_revisions',
        recordId: scheduleId.value,
        field: 'encrypted_payload',
      ),
      envelope,
    );
    try {
      lease.requireActive();
      if (clear.length != envelope.length - RecordEnvelope.overheadBytes) {
        throw const RedactedFailure(FailureCode.securityUnavailable);
      }
      final rule = HabitSchedulePayload.decodeRule(
        plaintext: clear,
        habitId: habitId,
        scheduleId: scheduleId,
        revision: revision,
        effectiveDay: row.read<String>('effective_local_date'),
        day: day,
      );
      if (rule == null || rule.rest) return null;
      return (scheduleId: scheduleId, revision: revision, target: rule.target);
    } finally {
      clear.fillRange(0, clear.length, 0);
    }
  }

  Future<HabitQuickLogResult> _write(
    HabitQuickLogAttempt attempt,
    int observed,
  ) async {
    final lease = attempt._lease;
    HabitQuickLogResult outcome;
    var atCommitBoundary = false;
    try {
      outcome = await _db.transaction(() async {
        lease.requireActive();
        final current = await _readRule(lease, attempt._habitId, attempt.day);
        lease.requireActive();
        if (current == null ||
            current.scheduleId != attempt._scheduleId ||
            current.revision != attempt._scheduleRevision) {
          return HabitQuickLogResult.reloadRequired;
        }
        final saved = await _logs.create(
          lease,
          id: attempt._logId,
          habitId: attempt._habitId,
          day: attempt.day,
          observedUnits: observed,
        );
        if (saved.scheduleId != attempt._scheduleId) {
          // Do not commit a row against a different semantic target. Any
          // newly written encrypted log rolls back with this transaction.
          throw const HabitLogConflict();
        }
        lease.requireActive();
        atCommitBoundary = true;
        return HabitQuickLogResult.saved;
      });
    } on HabitLogConflict {
      return HabitQuickLogResult.reloadRequired;
    } catch (_) {
      // Unknown/transport errors never trigger an automatic replay.
      if (atCommitBoundary) return HabitQuickLogResult.outcomeNeedsReload;
      try {
        lease.requireActive();
      } catch (_) {
        return HabitQuickLogResult.accessLost;
      }
      return HabitQuickLogResult.outcomeNeedsReload;
    }
    try {
      lease.requireActive();
    } catch (_) {
      return outcome == HabitQuickLogResult.saved
          ? HabitQuickLogResult.savedWhileLocked
          : HabitQuickLogResult.accessLost;
    }
    return outcome;
  }
}

/// A single attempt follows its original lease and authenticated schedule.
/// After any submitted write, reopen with a fresh read instead of repeating it
/// or making a replacement ID. The screen must discard this object on lock.
final class HabitQuickLogAttempt {
  HabitQuickLogAttempt._({
    required HabitQuickLogAction action,
    required PrivateAccessLease lease,
    required RecordId logId,
    required RecordId habitId,
    required this.day,
    required RecordId scheduleId,
    required int scheduleRevision,
    required HabitTarget target,
  }) : _action = action,
       _lease = lease,
       _logId = logId,
       _habitId = habitId,
       _scheduleId = scheduleId,
       _scheduleRevision = scheduleRevision,
       _target = target;

  final HabitQuickLogAction _action;
  final PrivateAccessLease _lease;
  final RecordId _logId;
  final RecordId _habitId;
  final RecordId _scheduleId;
  final int _scheduleRevision;
  final HabitTarget _target;
  final LocalDay day;
  bool _submitted = false;

  /// The screen may use atLeast/atMost/binary guidance, but should not
  /// reject an observation merely because the target was not met.
  HabitTarget get target {
    _lease.requireActive();
    return _target;
  }

  Future<HabitQuickLogResult> submit(int? observed) async {
    try {
      _lease.requireActive();
    } catch (_) {
      return HabitQuickLogResult.accessLost;
    }
    if (_submitted) return HabitQuickLogResult.reloadRequired;
    if (observed == null) return HabitQuickLogResult.missingObservation;
    if (observed < 0 ||
        (_target.measure == HabitMeasure.binary &&
            observed != 0 &&
            observed != 1)) {
      return HabitQuickLogResult.invalidObservation;
    }
    _submitted = true;
    return _action._write(this, observed);
  }
}
