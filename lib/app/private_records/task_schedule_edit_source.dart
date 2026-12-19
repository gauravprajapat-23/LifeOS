import '../../core/database/app_database.dart';
import '../../core/database/encrypted_title_store.dart';
import '../../core/database/planner_schedule_store.dart';
import '../../core/database/scheduled_record_editing.dart';
import '../../core/domain/repositories.dart';
import '../../core/domain/scheduled_days.dart';
import '../../core/errors/redacted_failure.dart';
import '../../core/security/life_os_crypto_channel.dart';
import 'scheduled_editor_controller.dart';

/// Inactive edit data source for an existing repeating Planner task. Gets
/// the current title and authenticated recurrence head from one DB snapshot.
final class TaskScheduleEditSource {
  TaskScheduleEditSource({
    required LifeOsDatabase database,
    required RecordCrypto crypto,
    DateTime Function()? clock,
  }) : _db = database,
       _clock = clock ?? DateTime.now,
       _titles = EncryptedTitleStore(
         database: database,
         crypto: crypto,
         kind: PrivateTitleKind.task,
         clock: clock,
       ),
       _schedules = PlannerScheduleStore(database: database, crypto: crypto),
       _editing = ScheduledRecordEditing(
         database: database,
         crypto: crypto,
         clock: clock,
       );

  final LifeOsDatabase _db;
  final DateTime Function() _clock;
  final EncryptedTitleStore _titles;
  final PlannerScheduleStore _schedules;
  final ScheduledRecordEditing _editing;

  /// Returns null if either the task or its recurrence no longer exists.
  /// This does not offer to overwrite missing or unauthentic schedule data.
  Future<TaskScheduleEditSession?> open(
    PrivateAccessLease lease, {
    required RecordId taskId,
    required RecordId newScheduleId,
  }) async {
    lease.requireActive();
    try {
      final session = await _db.transaction<TaskScheduleEditSession?>(() async {
        final title = await _titles.read(lease, taskId);
        if (title == null) return null;
        final head = await _schedules.readHead(lease, taskId: taskId);
        lease.requireActive();
        if (head == null) return null;
        return TaskScheduleEditSession._(
          lease: lease,
          clock: _clock,
          title: title,
          head: head,
          controller: ScheduledEditorController.forEdit(
            service: _editing,
            lease: lease,
            kind: ScheduledEditorKind.task,
            recordId: taskId,
            scheduleId: newScheduleId,
            expected: ScheduleEditVersion(
              titleRevision: title.revision,
              scheduleRevision: head.revision,
            ),
          ),
        );
      });
      lease.requireActive();
      return session;
    } on RedactedFailure {
      rethrow;
    } catch (_) {
      throw const RedactedFailure(FailureCode.ioFailure);
    }
  }
}

/// A single edit lifetime. The screen must call close on disposal or lock.
/// Only a new effective date, optional interval, and optional title may be
/// submitted. The recurrence anchor, end, frequency and weekday set stay
/// unchanged. A conflict or uncertain result requires a fresh open.
final class TaskScheduleEditSession {
  TaskScheduleEditSession._({
    required PrivateAccessLease lease,
    required DateTime Function() clock,
    required PrivateTitleSnapshot title,
    required PlannerScheduleHead head,
    required ScheduledEditorController controller,
  }) : _lease = lease,
       _clock = clock,
       _title = title,
       _head = head,
       _controller = controller;

  final PrivateAccessLease _lease;
  final DateTime Function() _clock;
  final ScheduledEditorController _controller;
  PrivateTitleSnapshot? _title;
  PlannerScheduleHead? _head;

  bool get busy => _controller.busy;

  String get title {
    _requireOpen();
    return _title!.title;
  }

  ScheduledDays get rule {
    _requireOpen();
    return _head!.rule;
  }

  LocalDay get effective {
    _requireOpen();
    return _head!.effective;
  }

  void close() {
    _controller.close();
    _title = null;
    _head = null;
  }

  void _requireOpen() {
    if (_head == null) {
      throw const RedactedFailure(FailureCode.permissionDenied);
    }
    try {
      _lease.requireActive();
    } catch (_) {
      close();
      throw const RedactedFailure(FailureCode.permissionDenied);
    }
  }

  Future<ScheduledEditorSave> save({
    required LocalDay effective,
    int? interval,
    String? newTitle,
  }) async {
    if (_head == null) return ScheduledEditorSave.closed;
    try {
      _requireOpen();
    } on RedactedFailure {
      return ScheduledEditorSave.accessLost;
    }
    if (busy) return ScheduledEditorSave.busy;
    final current = _head!;
    final original = current.rule;
    final now = _clock().toLocal();
    final today = LocalDay(now.year, now.month, now.day);
    if (effective.iso8601.compareTo(current.effective.iso8601) <= 0 ||
        effective.iso8601.compareTo(today.iso8601) < 0 ||
        (original.end != null &&
            effective.iso8601.compareTo(original.end!.iso8601) > 0)) {
      return ScheduledEditorSave.invalidDraft;
    }
    final ScheduledDays preserved;
    try {
      preserved = ScheduledDays(
        start: original.start,
        end: original.end,
        frequency: original.frequency,
        interval: interval ?? original.interval,
        weekdays: original.weekdays,
      );
    } on FormatException {
      return ScheduledEditorSave.invalidDraft;
    }
    final status = await _controller.save(
      TaskEditorDraft(
        effective: effective,
        schedule: preserved,
        title: newTitle,
      ),
    );
    if (status != ScheduledEditorSave.busy &&
        status != ScheduledEditorSave.invalidDraft) {
      close();
    }
    return status;
  }
}
