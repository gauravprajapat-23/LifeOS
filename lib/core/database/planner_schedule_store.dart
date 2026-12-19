import 'dart:convert';
import 'dart:typed_data';

import 'package:drift/drift.dart';

import '../domain/repositories.dart';
import '../domain/scheduled_days.dart';
import '../errors/redacted_failure.dart';
import '../security/life_os_crypto_channel.dart';
import '../security/record_envelope.dart';
import '../security/record_identity.dart';
import 'app_database.dart';
import 'encrypted_title_store.dart';

part 'planner_due_day.dart';

final class PlannerScheduleConflict implements Exception {
  const PlannerScheduleConflict();

  @override
  String toString() => 'LifeOS schedule changed or overlaps existing history';
}

final class PlannerScheduleHead {
  const PlannerScheduleHead({
    required this.id,
    required this.revision,
    required this.effective,
    required this.rule,
  });

  final RecordId id;
  final int revision;
  final LocalDay effective;
  final ScheduledDays rule;
}

final class PlannerOccurrence {
  const PlannerOccurrence(
    this.id,
    this.taskId,
    this.revisionId,
    this.day, {
    this.stateRevision = 0,
    this.completedAtMs,
  });

  final RecordId id;
  final RecordId taskId;
  final RecordId revisionId;
  final LocalDay day;
  final int stateRevision;
  final int? completedAtMs;

  bool get isCompleted => completedAtMs != null;
}

/// An authenticated snapshot for the chosen task and local day. A due day
/// need not have a materialized occurrence yet.
final class PlannerCompletionTarget {
  const PlannerCompletionTarget._(
    this.taskId,
    this.day,
    this.scheduleId,
    this.scheduleRevision,
    this.occurrence,
  );

  final RecordId taskId;
  final LocalDay day;
  final RecordId scheduleId;
  final int scheduleRevision;
  final PlannerOccurrence? occurrence;

  bool get isCompleted => occurrence?.isCompleted ?? false;

  bool _sameAs(PlannerCompletionTarget other) =>
      taskId == other.taskId &&
      day == other.day &&
      scheduleId == other.scheduleId &&
      scheduleRevision == other.scheduleRevision &&
      occurrence?.id == other.occurrence?.id &&
      occurrence?.stateRevision == other.occurrence?.stateRevision &&
      isCompleted == other.isCompleted;
}

/// Date-only recurrence persistence. No OS alarms, no key initialization, no
/// default lease, and no unencrypted schedule rule or user content in SQL.
final class PlannerScheduleStore {
  PlannerScheduleStore({
    required LifeOsDatabase database,
    required RecordCrypto crypto,
    DateTime Function()? clock,
  }) : _db = database,
       _crypto = crypto,
       _clock = clock ?? DateTime.now;

  final LifeOsDatabase _db;
  final RecordCrypto _crypto;
  final DateTime Function() _clock;

  static const _revisionTable = 'task_schedule_revisions';
  static const _occurrenceTable = 'task_occurrences';
  static const _maxPayloadBytes = 8192;

  /// Authenticates both the persisted recurrence rule and its row metadata.
  Future<PlannerScheduleHead?> readHead(
    PrivateAccessLease lease, {
    required RecordId taskId,
  }) => _guarded(lease, () async {
    _identity('tasks', taskId);
    final row = await _db
        .customSelect(
          'SELECT id, revision, effective_local_date, encrypted_payload '
          'FROM task_schedule_revisions WHERE task_id = ? '
          'ORDER BY revision DESC LIMIT 1',
          variables: [Variable<String>(taskId.value)],
        )
        .getSingleOrNull();
    lease.requireActive();
    if (row == null) return null;
    final rule = await _checkedRule(lease, taskId, row);
    lease.requireActive();
    final revision = row.read<int>('revision');
    if (revision < 1 || revision > 1000000000) {
      throw const RedactedFailure(FailureCode.corruptData);
    }
    return PlannerScheduleHead(
      id: RecordId(row.read<String>('id')),
      revision: revision,
      effective: _day(row.read<String>('effective_local_date')),
      rule: rule,
    );
  });

  /// Compare-and-swap append. Zero means no existing revision. Future rows
  /// already materialized must be reconciled explicitly by a later workflow.
  Future<int> appendRevision(
    PrivateAccessLease lease, {
    required RecordId taskId,
    required RecordId revisionId,
    required int expectedPrevious,
    required LocalDay effectiveFrom,
    required ScheduledDays rule,
  }) => _guarded(lease, () async {
    _identity('tasks', taskId);
    _identity(_revisionTable, revisionId);
    if (expectedPrevious < 0 ||
        expectedPrevious >= 1000000000 ||
        (rule.end != null &&
            rule.end!.iso8601.compareTo(effectiveFrom.iso8601) < 0)) {
      throw const RedactedFailure(FailureCode.invalidInput);
    }
    final revision = expectedPrevious + 1;
    return _db.transaction(() async {
      lease.requireActive();
      final latest = await _db
          .customSelect(
            'SELECT id, revision, effective_local_date, encrypted_payload '
            'FROM task_schedule_revisions WHERE task_id = ? '
            'ORDER BY revision DESC LIMIT 1',
            variables: [Variable<String>(taskId.value)],
          )
          .getSingleOrNull();
      lease.requireActive();
      if ((latest?.read<int>('revision') ?? 0) != expectedPrevious) {
        throw const PlannerScheduleConflict();
      }
      if (latest != null) {
        await _checkedRule(lease, taskId, latest);
        if (latest
                .read<String>('effective_local_date')
                .compareTo(effectiveFrom.iso8601) >=
            0) {
          throw const PlannerScheduleConflict();
        }
      }
      final overlapping = await _db
          .customSelect(
            'SELECT 1 AS found FROM task_occurrences '
            'WHERE task_id = ? AND local_date >= ? LIMIT 1',
            variables: [
              Variable<String>(taskId.value),
              Variable<String>(effectiveFrom.iso8601),
            ],
          )
          .getSingleOrNull();
      lease.requireActive();
      if (overlapping != null) throw const PlannerScheduleConflict();
      final weekdays = rule.weekdays.toList()..sort();
      final encrypted = await _seal(lease, _revisionTable, revisionId, {
        'v': 1,
        'task': taskId.value,
        'revision': revision,
        'effective': effectiveFrom.iso8601,
        'start': rule.start.iso8601,
        'end': rule.end?.iso8601,
        'frequency': rule.frequency.name,
        'interval': rule.interval,
        'weekdays': weekdays,
      });
      final stamp = _clock().millisecondsSinceEpoch;
      final count = await _db.customUpdate(
        'INSERT INTO task_schedule_revisions '
        '(id, task_id, revision, effective_local_date, encrypted_payload, '
        'created_at_ms, updated_at_ms) VALUES (?, ?, ?, ?, ?, ?, ?) '
        'ON CONFLICT(id) DO NOTHING',
        variables: [
          Variable<String>(revisionId.value),
          Variable<String>(taskId.value),
          Variable<int>(revision),
          Variable<String>(effectiveFrom.iso8601),
          Variable<Uint8List>(encrypted),
          Variable<int>(stamp),
          Variable<int>(stamp),
        ],
        updates: {_db.taskScheduleRevisions},
        updateKind: UpdateKind.insert,
      );
      lease.requireActive();
      if (count != 1) throw const PlannerScheduleConflict();
      return revision;
    });
  });

  /// Materialize at most one row, using a caller-generated opaque ID only when
  /// insertion is needed. No row is written for a non-scheduled day.
  Future<PlannerOccurrence?> ensureOccurrence(
    PrivateAccessLease lease, {
    required RecordId taskId,
    required RecordId newOccurrenceId,
    required LocalDay day,
  }) => _guarded(lease, () async {
    _identity('tasks', taskId);
    _identity(_occurrenceTable, newOccurrenceId);
    final key = plannerOccurrenceKey(day);
    return _db.transaction(() async {
      lease.requireActive();
      final existing = await _existing(lease, taskId, day, key);
      if (existing != null) return existing;
      final effective = await _db
          .customSelect(
            'SELECT id, revision, effective_local_date, encrypted_payload '
            'FROM task_schedule_revisions WHERE task_id = ? '
            'AND effective_local_date <= ? ORDER BY revision DESC LIMIT 1',
            variables: [
              Variable<String>(taskId.value),
              Variable<String>(day.iso8601),
            ],
          )
          .getSingleOrNull();
      lease.requireActive();
      if (effective == null) return null;
      final rule = await _checkedRule(lease, taskId, effective);
      if (!rule.includes(day)) return null;
      final revisionId = RecordId(effective.read<String>('id'));
      final encrypted = await _seal(lease, _occurrenceTable, newOccurrenceId, {
        'v': 1,
        'task': taskId.value,
        'revision': revisionId.value,
        'date': day.iso8601,
        'key': key,
      });
      final stamp = _clock().millisecondsSinceEpoch;
      final count = await _db.customUpdate(
        'INSERT INTO task_occurrences '
        '(id, task_id, schedule_revision_id, occurrence_key, local_date, '
        'encrypted_payload, created_at_ms, updated_at_ms) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?) '
        'ON CONFLICT(task_id, occurrence_key) DO NOTHING',
        variables: [
          Variable<String>(newOccurrenceId.value),
          Variable<String>(taskId.value),
          Variable<String>(revisionId.value),
          Variable<String>(key),
          Variable<String>(day.iso8601),
          Variable<Uint8List>(encrypted),
          Variable<int>(stamp),
          Variable<int>(stamp),
        ],
        updates: {_db.taskOccurrences},
        updateKind: UpdateKind.insert,
      );
      lease.requireActive();
      if (count == 1) {
        return PlannerOccurrence(newOccurrenceId, taskId, revisionId, day);
      }
      final committed = await _existing(lease, taskId, day, key);
      if (committed == null) throw const PlannerScheduleConflict();
      return committed;
    });
  });

  /// Load completion state without creating an occurrence or trusting an
  /// unauthenticated historical row. A non-due day has no completion action.
  Future<PlannerCompletionTarget?> readCompletionTarget(
    PrivateAccessLease lease, {
    required RecordId taskId,
    required LocalDay day,
  }) => _guarded(
    lease,
    () => _db.transaction(() => _completionTarget(lease, taskId, day)),
  );

  /// Apply an explicit chosen state, not a toggle of whatever is current.
  /// Compare the original due slot and row inside the write transaction.
  /// A new occurrence plus its first completion either both commit or neither.
  Future<PlannerCompletionTarget> applyCompletionTarget(
    PrivateAccessLease lease, {
    required PlannerCompletionTarget expected,
    required bool completed,
    RecordId? newOccurrenceId,
  }) => _guarded(
    lease,
    () => _db.transaction(() async {
      final target = await _completionTarget(
        lease,
        expected.taskId,
        expected.day,
      );
      if (target == null || !expected._sameAs(target)) {
        throw const PlannerScheduleConflict();
      }
      if (target.isCompleted == completed) return target;
      var occurrence = target.occurrence;
      if (occurrence == null) {
        if (!completed || newOccurrenceId == null) {
          throw const RedactedFailure(FailureCode.invalidInput);
        }
        occurrence = await ensureOccurrence(
          lease,
          taskId: target.taskId,
          newOccurrenceId: newOccurrenceId,
          day: target.day,
        );
        if (occurrence == null ||
            occurrence.id != newOccurrenceId ||
            occurrence.revisionId != target.scheduleId ||
            occurrence.stateRevision != 0) {
          throw const PlannerScheduleConflict();
        }
      }
      final saved = await setOccurrenceCompleted(
        lease,
        taskId: target.taskId,
        occurrenceId: occurrence.id,
        day: target.day,
        expectedStateRevision: occurrence.stateRevision,
        completed: completed,
      );
      lease.requireActive();
      return PlannerCompletionTarget._(
        target.taskId,
        target.day,
        target.scheduleId,
        target.scheduleRevision,
        saved,
      );
    }),
  );

  Future<PlannerCompletionTarget?> _completionTarget(
    PrivateAccessLease lease,
    RecordId taskId,
    LocalDay day,
  ) async {
    _identity('tasks', taskId);
    final key = plannerOccurrenceKey(day);
    final effective = await _db
        .customSelect(
          'SELECT id, revision, effective_local_date, '
          'CASE WHEN length(encrypted_payload) <= $_maxPayloadBytes '
          'THEN encrypted_payload END AS encrypted_payload '
          'FROM task_schedule_revisions WHERE task_id = ? '
          'AND EXISTS (SELECT 1 FROM tasks WHERE tasks.id = task_schedule_revisions.task_id) '
          'AND effective_local_date <= ? ORDER BY revision DESC LIMIT 1',
          variables: [
            Variable<String>(taskId.value),
            Variable<String>(day.iso8601),
          ],
        )
        .getSingleOrNull();
    lease.requireActive();
    final coordinates = await _db
        .customSelect(
          'SELECT id, occurrence_key, local_date FROM task_occurrences '
          'WHERE task_id = ? AND (local_date = ? OR occurrence_key = ?) LIMIT 2',
          variables: [
            Variable<String>(taskId.value),
            Variable<String>(day.iso8601),
            Variable<String>(key),
          ],
        )
        .get();
    lease.requireActive();
    if (coordinates.length > 1 ||
        coordinates.any(
          (row) =>
              row.read<String>('occurrence_key') != key ||
              row.read<String>('local_date') != day.iso8601,
        )) {
      throw const RedactedFailure(FailureCode.corruptData);
    }
    if (effective == null ||
        !(await _checkedRule(lease, taskId, effective)).includes(day)) {
      if (coordinates.isNotEmpty) {
        throw const RedactedFailure(FailureCode.corruptData);
      }
      return null;
    }
    final scheduleId = RecordId(effective.read<String>('id'));
    final scheduleRevision = effective.read<int>('revision');
    if (scheduleRevision < 1 || scheduleRevision > 1000000000) {
      throw const RedactedFailure(FailureCode.corruptData);
    }
    final occurrence = coordinates.isEmpty
        ? null
        : await _existing(lease, taskId, day, key);
    if (coordinates.isNotEmpty &&
        (occurrence == null ||
            occurrence.id.value != coordinates.single.read<String>('id') ||
            occurrence.revisionId != scheduleId)) {
      throw const RedactedFailure(FailureCode.corruptData);
    }
    lease.requireActive();
    return PlannerCompletionTarget._(
      taskId,
      day,
      scheduleId,
      scheduleRevision,
      occurrence,
    );
  }

  /// Read a materialized occurrence without creating one.
  Future<PlannerOccurrence?> readOccurrence(
    PrivateAccessLease lease, {
    required RecordId taskId,
    required LocalDay day,
  }) => _guarded(lease, () async {
    _identity('tasks', taskId);
    return _existing(lease, taskId, day, plannerOccurrenceKey(day));
  });

  /// Complete or reopen an existing occurrence without touching its schedule.
  /// A stale state revision cannot overwrite a newer change. Retrying the
  /// requested state at the current revision is a no-op.
  Future<PlannerOccurrence> setOccurrenceCompleted(
    PrivateAccessLease lease, {
    required RecordId taskId,
    required RecordId occurrenceId,
    required LocalDay day,
    required int expectedStateRevision,
    required bool completed,
  }) => _guarded(lease, () async {
    _identity('tasks', taskId);
    _identity(_occurrenceTable, occurrenceId);
    if (expectedStateRevision < 0 || expectedStateRevision > 1000000000) {
      throw const RedactedFailure(FailureCode.invalidInput);
    }
    final key = plannerOccurrenceKey(day);
    return _db.transaction(() async {
      lease.requireActive();
      final existing = await _readStoredOccurrence(lease, taskId, day, key);
      if (existing == null) throw const PlannerScheduleConflict();
      final current = existing.occurrence;
      if (current.id != occurrenceId ||
          current.stateRevision != expectedStateRevision) {
        throw const PlannerScheduleConflict();
      }
      if (current.isCompleted == completed) return current;
      if (current.stateRevision >= 1000000000) {
        throw const PlannerScheduleConflict();
      }
      final nextRevision = current.stateRevision + 1;
      final stamp = _clock().millisecondsSinceEpoch;
      if (stamp < 0) throw const RedactedFailure(FailureCode.invalidInput);
      final completedAt = completed ? stamp : null;
      final encrypted = await _seal(lease, _occurrenceTable, occurrenceId, {
        'v': 2,
        'task': taskId.value,
        'revision': current.revisionId.value,
        'date': day.iso8601,
        'key': key,
        'stateRevision': nextRevision,
        'completedAtMs': completedAt,
      });
      lease.requireActive();
      final count = await _db.customUpdate(
        'UPDATE task_occurrences SET encrypted_payload = ?, updated_at_ms = ? '
        'WHERE id = ? AND task_id = ? AND occurrence_key = ? '
        'AND encrypted_payload = ?',
        variables: [
          Variable<Uint8List>(encrypted),
          Variable<int>(stamp),
          Variable<String>(occurrenceId.value),
          Variable<String>(taskId.value),
          Variable<String>(key),
          Variable<Uint8List>(existing.envelope),
        ],
        updates: {_db.taskOccurrences},
        updateKind: UpdateKind.update,
      );
      lease.requireActive();
      if (count != 1) throw const PlannerScheduleConflict();
      return PlannerOccurrence(
        occurrenceId,
        taskId,
        current.revisionId,
        day,
        stateRevision: nextRevision,
        completedAtMs: completedAt,
      );
    });
  });

  Future<PlannerOccurrence?> _existing(
    PrivateAccessLease lease,
    RecordId taskId,
    LocalDay day,
    String key,
  ) async => (await _readStoredOccurrence(lease, taskId, day, key))?.occurrence;

  Future<({PlannerOccurrence occurrence, Uint8List envelope})?>
  _readStoredOccurrence(
    PrivateAccessLease lease,
    RecordId taskId,
    LocalDay day,
    String key,
  ) async {
    final row = await _db
        .customSelect(
          'SELECT id, schedule_revision_id, local_date, '
          'CASE WHEN length(encrypted_payload) <= $_maxPayloadBytes '
          'THEN encrypted_payload END AS encrypted_payload '
          'FROM task_occurrences WHERE task_id = ? AND occurrence_key = ?',
          variables: [Variable<String>(taskId.value), Variable<String>(key)],
        )
        .getSingleOrNull();
    lease.requireActive();
    if (row == null) return null;
    final id = RecordId(row.read<String>('id'));
    final revisionId = RecordId(row.read<String>('schedule_revision_id'));
    final data = await _open(lease, _occurrenceTable, id, row);
    if (data['task'] != taskId.value ||
        data['revision'] != revisionId.value ||
        data['date'] != day.iso8601 ||
        row.read<String>('local_date') != day.iso8601 ||
        data['key'] != key) {
      throw const RedactedFailure(FailureCode.corruptData);
    }
    final v = data['v'];
    final int stateRevision;
    final int? completedAt;
    if (v == 1 && data.length == 5) {
      stateRevision = 0;
      completedAt = null;
    } else if (v == 2 &&
        data.length == 7 &&
        data['stateRevision'] is int &&
        data.containsKey('completedAtMs')) {
      stateRevision = data['stateRevision'] as int;
      final stamp = data['completedAtMs'];
      if (stateRevision < 1 ||
          stateRevision > 1000000000 ||
          (stamp != null && (stamp is! int || stamp < 0))) {
        throw const RedactedFailure(FailureCode.corruptData);
      }
      completedAt = stamp as int?;
    } else {
      throw const RedactedFailure(FailureCode.corruptData);
    }
    return (
      occurrence: PlannerOccurrence(
        id,
        taskId,
        revisionId,
        day,
        stateRevision: stateRevision,
        completedAtMs: completedAt,
      ),
      envelope: row.read<Uint8List>('encrypted_payload'),
    );
  }

  Future<ScheduledDays> _checkedRule(
    PrivateAccessLease lease,
    RecordId taskId,
    QueryRow row,
  ) async {
    final id = RecordId(row.read<String>('id'));
    final data = await _open(lease, _revisionTable, id, row);
    try {
      if (data.length != 9 ||
          data['task'] != taskId.value ||
          data['revision'] is! int ||
          data['revision'] != row.read<int>('revision') ||
          data['effective'] != row.read<String>('effective_local_date')) {
        throw const FormatException('Schedule metadata does not match');
      }
      final effective = _day(data['effective'] as String);
      final end = data['end'] == null ? null : _day(data['end'] as String);
      final days = (data['weekdays'] as List<dynamic>).cast<int>();
      if (days.toSet().length != days.length ||
          (end != null && end.iso8601.compareTo(effective.iso8601) < 0)) {
        throw const FormatException('Invalid planner schedule');
      }
      return ScheduledDays(
        start: _day(data['start'] as String),
        end: end,
        frequency: RepeatFrequency.values.byName(data['frequency'] as String),
        interval: data['interval'] as int,
        weekdays: days.toSet(),
      );
    } catch (_) {
      throw const RedactedFailure(FailureCode.corruptData);
    }
  }

  static LocalDay _day(String value) {
    final parts = value.split('-');
    if (parts.length != 3) throw const FormatException('Invalid date');
    final day = LocalDay(
      int.parse(parts[0]),
      int.parse(parts[1]),
      int.parse(parts[2]),
    );
    if (day.iso8601 != value) throw const FormatException('Invalid date');
    return day;
  }

  static RecordIdentity _identity(String namespace, RecordId id) =>
      RecordIdentity(
        namespace: namespace,
        recordId: id.value,
        field: 'encrypted_payload',
      );

  Future<Uint8List> _seal(
    PrivateAccessLease lease,
    String namespace,
    RecordId id,
    Map<String, Object?> body,
  ) async {
    lease.requireActive();
    final clear = Uint8List.fromList(utf8.encode(jsonEncode(body)));
    try {
      final envelope = await _crypto.seal(_identity(namespace, id), clear);
      lease.requireActive();
      RecordEnvelope.validate(envelope);
      if (envelope.length != clear.length + RecordEnvelope.overheadBytes) {
        throw const RedactedFailure(FailureCode.securityUnavailable);
      }
      return envelope;
    } finally {
      clear.fillRange(0, clear.length, 0);
    }
  }

  Future<Map<String, dynamic>> _open(
    PrivateAccessLease lease,
    String namespace,
    RecordId id,
    QueryRow row,
  ) async {
    lease.requireActive();
    final envelope = row.readNullable<Uint8List>('encrypted_payload');
    if (envelope == null || envelope.length > _maxPayloadBytes) {
      throw const RedactedFailure(FailureCode.corruptData);
    }
    RecordEnvelope.validate(envelope);
    final clear = await _crypto.open(_identity(namespace, id), envelope);
    try {
      lease.requireActive();
      try {
        final data = jsonDecode(utf8.decode(clear));
        if (data is! Map<String, dynamic> ||
            data['v'] is! int ||
            (data['v'] != 1 &&
                !(namespace == _occurrenceTable && data['v'] == 2))) {
          throw const FormatException('Invalid planner record');
        }
        return data;
      } catch (_) {
        throw const RedactedFailure(FailureCode.corruptData);
      }
    } finally {
      clear.fillRange(0, clear.length, 0);
    }
  }

  Future<T> _guarded<T>(
    PrivateAccessLease lease,
    Future<T> Function() work,
  ) async {
    lease.requireActive();
    try {
      final result = await work();
      lease.requireActive();
      return result;
    } on RedactedFailure {
      rethrow;
    } on PlannerScheduleConflict {
      rethrow;
    } catch (_) {
      throw const RedactedFailure(FailureCode.ioFailure);
    }
  }
}
