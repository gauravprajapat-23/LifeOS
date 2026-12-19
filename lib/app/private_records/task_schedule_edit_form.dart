import 'package:material_ui/material_ui.dart';

import '../../core/database/encrypted_title_store.dart';
import '../../core/domain/repositories.dart';
import '../../core/domain/scheduled_days.dart';
import '../bootstrap/private_access_runtime.dart';
import '../design/lifeos_screen.dart';
import 'scheduled_editor_controller.dart';
import 'task_schedule_edit_source.dart';

/// Inactive form: record authorization comes only from the protected runtime.
/// The caller supplies a preallocated revision ID. No route is registered.
class TaskScheduleEditForm extends StatefulWidget {
  const TaskScheduleEditForm({
    super.key,
    required this.source,
    required this.runtime,
    required this.taskId,
    required this.newScheduleId,
    required this.onSaved,
  });

  final TaskScheduleEditSource source;
  final PrivateAccessRuntime runtime;
  final RecordId taskId;
  final RecordId newScheduleId;
  final VoidCallback onSaved;

  @override
  State<TaskScheduleEditForm> createState() => _TaskScheduleEditFormState();
}

class _TaskScheduleEditFormState extends State<TaskScheduleEditForm>
    with WidgetsBindingObserver {
  final _form = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _interval = TextEditingController();
  final _effective = TextEditingController();
  PrivateAccessLease? _lease;
  TaskScheduleEditSession? _session;
  ScheduledDays? _original;
  LocalDay? _previousEffective;
  String? _message;
  bool _locked = false;
  bool _loading = true;
  bool _saving = false;
  bool _finished = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.runtime.recordChanges.addListener(_checkAccess);
    try {
      _lease = widget.runtime.requireRecordsLease();
    } catch (_) {
      _lock();
      return;
    }
    if (_checkAccess()) _load();
  }

  @override
  void didUpdateWidget(covariant TaskScheduleEditForm oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.runtime, widget.runtime)) {
      oldWidget.runtime.recordChanges.removeListener(_checkAccess);
      widget.runtime.recordChanges.addListener(_checkAccess);
      _lock();
    }
    if (!identical(oldWidget.source, widget.source) ||
        oldWidget.taskId != widget.taskId ||
        oldWidget.newScheduleId != widget.newScheduleId) {
      _lock();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) _lock();
  }

  bool _checkAccess() {
    if (_locked) return false;
    try {
      final original = _lease;
      if (original != null &&
          identical(original, widget.runtime.requireRecordsLease())) {
        return true;
      }
      _lock();
      return false;
    } catch (_) {
      _lock();
      return false;
    }
  }

  void _clear() {
    final context = _form.currentContext;
    if (context != null) FocusScope.of(context).unfocus();
    _session?.close();
    _session = null;
    _original = null;
    _previousEffective = null;
    _title.clear();
    _interval.clear();
    _effective.clear();
  }

  void _lock() {
    if (!mounted || _locked) return;
    _lease = null;
    _clear();
    setState(() {
      _locked = true;
      _message = null;
    });
  }

  Future<void> _load() async {
    final original = _lease;
    if (original == null) return;
    TaskScheduleEditSession? opening;
    try {
      opening = await widget.source.open(
        original,
        taskId: widget.taskId,
        newScheduleId: widget.newScheduleId,
      );
      if (!mounted || !_checkAccess()) {
        opening?.close();
        return;
      }
      if (opening == null) {
        setState(() {
          _finished = true;
          _message =
              'The task or its repeating schedule is no longer available.';
        });
        return;
      }
      final rule = opening.rule;
      final title = opening.title;
      final effective = opening.effective;
      _title.text = title;
      _interval.text = rule.interval.toString();
      setState(() {
        _session = opening;
        _original = rule;
        _previousEffective = effective;
      });
    } catch (_) {
      opening?.close();
      if (mounted && _checkAccess()) {
        setState(() {
          _finished = true;
          _message = 'The saved schedule could not be opened. Reopen Planner to try again.';
        });
      }
    } finally {
      if (mounted && !_locked) setState(() => _loading = false);
    }
  }

  static LocalDay? _day(String text) {
    final value = text.trim();
    final match = RegExp(r'^([0-9]{4})-([0-9]{2})-([0-9]{2})$')
        .firstMatch(value);
    if (match == null || match.end != value.length) return null;
    try {
      return LocalDay(
        int.parse(match.group(1)!),
        int.parse(match.group(2)!),
        int.parse(match.group(3)!),
      );
    } on FormatException {
      return null;
    }
  }

  static int? _repeatEvery(String text) {
    final value = text.trim();
    final match = RegExp(r'^[0-9]{1,3}$').firstMatch(value);
    if (match == null || match.end != value.length) return null;
    final number = int.tryParse(value);
    return number == null || number < 1 || number > 366 ? null : number;
  }

  Future<void> _save() async {
    if (!_checkAccess() ||
        _saving ||
        _finished ||
        _form.currentState?.validate() != true) {
      return;
    }
    final session = _session;
    if (session == null) return;
    setState(() {
      _saving = true;
      _message = null;
    });
    ScheduledEditorSave status;
    try {
      status = await session.save(
        effective: _day(_effective.text)!,
        interval: _repeatEvery(_interval.text)!,
        newTitle: _title.text,
      );
    } catch (_) {
      status = ScheduledEditorSave.outcomeNeedsReload;
    }
    if (!mounted || !_checkAccess()) return;
    if (status == ScheduledEditorSave.accessLost ||
        status == ScheduledEditorSave.savedWhileLocked) {
      _lock();
      return;
    }

    final retryable =
        status == ScheduledEditorSave.invalidDraft ||
        status == ScheduledEditorSave.busy;
    if (!retryable) _clear();
    setState(() {
      _saving = false;
      _finished = !retryable;
      _message = switch (status) {
        ScheduledEditorSave.saved => 'Task schedule saved.',
        ScheduledEditorSave.invalidDraft => 'Choose a valid effective date today or later, after the current revision, and no later than the saved end date.',
        ScheduledEditorSave.busy => 'A save is already in progress.',
        ScheduledEditorSave.conflictReload => 'The schedule changed or overlaps existing occurrences. Reopen the task before retrying.',
        ScheduledEditorSave.closed || ScheduledEditorSave.outcomeNeedsReload =>
          'The save could not be confirmed. Reopen the task before retrying.',
        ScheduledEditorSave.accessLost ||
        ScheduledEditorSave.savedWhileLocked => null,
      };
    });
    if (status == ScheduledEditorSave.saved) widget.onSaved();
  }

  @override
  void dispose() {
    widget.runtime.recordChanges.removeListener(_checkAccess);
    WidgetsBinding.instance.removeObserver(this);
    _session?.close();
    _title.dispose();
    _interval.dispose();
    _effective.dispose();
    super.dispose();
  }

  String _weekdays(ScheduledDays rule) {
    if (rule.weekdays.isEmpty) return 'First date’s weekday';
    const names = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final sorted = rule.weekdays.toList()..sort();
    return sorted.map((day) => names[day - 1]).join(', ');
  }

  @override
  Widget build(BuildContext context) {
    final rule = _original;
    return LifeOsScreen(
      title: 'Edit repeating task',
      actions: [
        if (!_locked && !_loading && !_finished && rule != null)
          FilledButton(
            onPressed: _saving ? null : _save,
            child: const Text('Save changes'),
          ),
      ],
      children: [
        if (_locked)
          const LifeOsNotice(
            title: 'Planner locked',
            message: 'Reopen Planner to check the task before retrying.',
          )
        else if (_loading)
          const LifeOsNotice(
            title: 'Opening task schedule',
            message: 'Reading the saved recurrence.',
            busy: true,
          )
        else if (rule != null && !_finished)
          Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: const Text('Saved repeat settings'),
                ),
                Text('Frequency: ${rule.frequency.name}'),
                Text('First date: ${rule.start.iso8601}'),
                Text('End date: ${rule.end?.iso8601 ?? 'No end date'}'),
                if (rule.frequency == RepeatFrequency.weekly)
                  Text('Weekdays: ${_weekdays(rule)}'),
                Text(
                  'Current revision took effect: ${_previousEffective!.iso8601}',
                ),
                const Text(
                  'These settings and prior occurrences are retained.',
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _title,
                  enabled: !_saving,
                  autocorrect: false,
                  enableSuggestions: false,
                  enableIMEPersonalizedLearning: false,
                  decoration: const InputDecoration(labelText: 'Task title'),
                  validator: (value) {
                    final title = value?.trim() ?? '';
                    if (title.isEmpty ||
                        title.length > 160 ||
                        RegExp(r'[\x00-\x1f\x7f]').hasMatch(title)) {
                      return 'Enter a single-line title of 1 to 160 characters.';
                    }
                    return null;
                  },
                ),
                TextFormField(
                  controller: _interval,
                  enabled: !_saving,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: switch (rule.frequency) {
                      RepeatFrequency.daily => 'Repeat every N days',
                      RepeatFrequency.weekly => 'Repeat every N weeks',
                      RepeatFrequency.monthly => 'Repeat every N months',
                    },
                  ),
                  validator: (value) => _repeatEvery(value ?? '') == null
                      ? 'Enter a whole number from 1 to 366.'
                      : null,
                ),
                TextFormField(
                  controller: _effective,
                  enabled: !_saving,
                  decoration: const InputDecoration(
                    labelText: 'Apply changes from',
                    hintText: 'YYYY-MM-DD',
                  ),
                  validator: (value) => _day(value ?? '') == null
                      ? 'Enter a valid effective date in YYYY-MM-DD format.'
                      : null,
                ),
              ],
            ),
          ),
        if (!_locked && _message != null)
          LifeOsNotice(title: 'Schedule status', message: _message!),
        if (!_locked && _saving)
          const LifeOsNotice(
            title: 'Saving schedule',
            message: 'Please wait.',
            busy: true,
          ),
      ],
    );
  }
}
