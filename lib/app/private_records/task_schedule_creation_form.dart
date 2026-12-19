import 'package:material_ui/material_ui.dart';

import '../../core/database/encrypted_title_store.dart';
import '../../core/database/scheduled_record_creation.dart';
import '../../core/domain/repositories.dart';
import '../../core/domain/scheduled_days.dart';
import '../design/lifeos_screen.dart';
import 'scheduled_editor_controller.dart';

/// Inactive Planner repeat form. Supports creating a new Task and its first
/// daily, weekly or monthly schedule; it cannot edit an existing record.
/// The caller must supply a verified session lease and fixed opaque IDs.
/// No draft, reminder, editor route or device service is registered here.
class TaskScheduleCreationForm extends StatefulWidget {
  const TaskScheduleCreationForm({
    super.key,
    required this.creation,
    required this.lease,
    required this.leaseChanges,
    required this.taskId,
    required this.scheduleId,
    required this.onSaved,
  });

  final ScheduledRecordCreation creation;
  final PrivateAccessLease lease;
  final Listenable leaseChanges;
  final RecordId taskId;
  final RecordId scheduleId;

  /// Invoked only after an acknowledged save while the form is still active.
  final VoidCallback onSaved;

  @override
  State<TaskScheduleCreationForm> createState() => _TaskScheduleCreationState();
}

class _TaskScheduleCreationState extends State<TaskScheduleCreationForm>
    with WidgetsBindingObserver {
  final _form = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _start = TextEditingController();
  final _end = TextEditingController();
  final _interval = TextEditingController(text: '1');
  late final ScheduledEditorController _submit;
  RepeatFrequency _frequency = RepeatFrequency.daily;
  bool _locked = false;
  bool _busy = false;
  bool _finished = false;
  String? _message;

  @override
  void initState() {
    super.initState();
    _submit = ScheduledEditorController.forCreate(
      service: widget.creation,
      lease: widget.lease,
      kind: ScheduledEditorKind.task,
      recordId: widget.taskId,
      scheduleId: widget.scheduleId,
    );
    WidgetsBinding.instance.addObserver(this);
    widget.leaseChanges.addListener(_checkLease);
    _checkLease();
  }

  @override
  void didUpdateWidget(covariant TaskScheduleCreationForm oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(widget.leaseChanges, oldWidget.leaseChanges)) {
      oldWidget.leaseChanges.removeListener(_checkLease);
      widget.leaseChanges.addListener(_checkLease);
      _lock();
    }
    if (!identical(widget.lease, oldWidget.lease) ||
        !identical(widget.creation, oldWidget.creation) ||
        widget.taskId != oldWidget.taskId ||
        widget.scheduleId != oldWidget.scheduleId) {
      // Do not transfer a draft or any result to a different editor/lease.
      _lock();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) _lock();
  }

  bool _checkLease() {
    if (_locked) return false;
    try {
      widget.lease.requireActive();
      return true;
    } catch (_) {
      _lock();
      return false;
    }
  }

  void _wipe() {
    _title.clear();
    _start.clear();
    _end.clear();
    _interval.clear();
  }

  void _lock() {
    if (!mounted || _locked) return;
    _submit.close();
    setState(() {
      _locked = true;
      _frequency = RepeatFrequency.daily;
      _message = null;
    });
    final formContext = _form.currentContext;
    if (formContext != null) FocusScope.of(formContext).unfocus();
    _wipe();
  }

  static LocalDay? _parseDay(String text) {
    final normalized = text.trim();
    final pattern = RegExp(r'^([0-9]{4})-([0-9]{2})-([0-9]{2})$');
    final match = pattern.firstMatch(normalized);
    if (match == null || match.end != normalized.length) return null;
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

  static int? _parseInterval(String text) {
    final value = text.trim();
    if (!RegExp(r'^[0-9]{1,3}$').hasMatch(value)) return null;
    final number = int.tryParse(value);
    return number == null || number < 1 || number > 366 ? null : number;
  }

  Future<void> _save() async {
    if (_busy ||
        _finished ||
        !_checkLease() ||
        _form.currentState?.validate() != true) {
      return;
    }
    final start = _parseDay(_start.text)!;
    final rule = ScheduledDays(
      start: start,
      frequency: _frequency,
      interval: _parseInterval(_interval.text)!,
      end: _parseDay(_end.text),
    );
    setState(() {
      _busy = true;
      _message = null;
    });

    final result = await _submit.save(
      TaskEditorDraft(effective: start, schedule: rule, title: _title.text),
    );
    if (!mounted || !_checkLease()) return;

    final editable =
        result == ScheduledEditorSave.invalidDraft ||
        result == ScheduledEditorSave.busy;
    setState(() {
      _busy = false;
      _finished = !editable;
      _message = switch (result) {
        ScheduledEditorSave.saved => null,
        ScheduledEditorSave.invalidDraft =>
          'Check the title and repeat dates before saving.',
        ScheduledEditorSave.busy => 'A save is already in progress.',
        ScheduledEditorSave.accessLost || ScheduledEditorSave.closed =>
          'Access ended. Reopen Planner to check the record before retrying.',
        ScheduledEditorSave.conflictReload =>
          'This record changed. Reopen Planner before trying again.',
        ScheduledEditorSave.savedWhileLocked =>
          'The task saved. Reopen Planner to view it.',
        ScheduledEditorSave.outcomeNeedsReload =>
          'The save could not be confirmed. Reopen Planner before retrying.',
      };
    });
    if (_finished) _wipe();
    if (result == ScheduledEditorSave.saved) widget.onSaved();
  }

  @override
  void dispose() {
    widget.leaseChanges.removeListener(_checkLease);
    WidgetsBinding.instance.removeObserver(this);
    _submit.close();
    _title.dispose();
    _start.dispose();
    _end.dispose();
    _interval.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LifeOsScreen(
      title: 'New repeating task',
      actions: [
        if (!_locked && !_finished)
          FilledButton(
            onPressed: _busy ? null : _save,
            child: const Text('Save repeating task'),
          ),
      ],
      children: [
        if (_locked)
          const LifeOsNotice(
            title: 'Planner locked',
            message: 'Reopen Planner to check the record before retrying.',
          )
        else if (_finished && _message == null)
          const LifeOsNotice(
            title: 'Task saved',
            message: 'The repeat schedule was saved.',
          )
        else if (!_finished)
          Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextFormField(
                  controller: _title,
                  enabled: !_busy,
                  autocorrect: false,
                  enableSuggestions: false,
                  enableIMEPersonalizedLearning: false,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(labelText: 'Task title'),
                  validator: (value) {
                    final title = value?.trim() ?? '';
                    if (title.isEmpty) return 'Enter a task title.';
                    if (title.length > 160 ||
                        RegExp(r'[\x00-\x1F\x7F]').hasMatch(title)) {
                      return 'Enter a single-line title of no more than 160 characters.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _start,
                  enabled: !_busy,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'First date',
                    hintText: 'YYYY-MM-DD',
                  ),
                  validator: (value) => _parseDay(value ?? '') == null
                      ? 'Enter a valid date in YYYY-MM-DD format.'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _end,
                  enabled: !_busy,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Last date (optional)',
                    hintText: 'YYYY-MM-DD',
                  ),
                  validator: (value) {
                    if ((value ?? '').trim().isEmpty) return null;
                    final end = _parseDay(value!);
                    if (end == null) {
                      return 'Enter a valid date in YYYY-MM-DD format.';
                    }
                    final start = _parseDay(_start.text);
                    if (start != null &&
                        end.iso8601.compareTo(start.iso8601) < 0) {
                      return 'Last date must be on or after the first date.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                Semantics(header: true, child: const Text('Repeat frequency')),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final frequency in RepeatFrequency.values)
                      ChoiceChip(
                        selected: _frequency == frequency,
                        label: Text(switch (frequency) {
                          RepeatFrequency.daily => 'Daily',
                          RepeatFrequency.weekly => 'Weekly',
                          RepeatFrequency.monthly => 'Monthly',
                        }),
                        onSelected: _busy
                            ? null
                            : (selected) {
                                if (selected) {
                                  setState(() => _frequency = frequency);
                                }
                              },
                      ),
                  ],
                ),
                Text(switch (_frequency) {
                  RepeatFrequency.daily => 'Repeats from the first date.',
                  RepeatFrequency.weekly =>
                    'Repeats on the first date’s weekday.',
                  RepeatFrequency.monthly =>
                    'Months without that calendar date are skipped.',
                }),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _interval,
                  enabled: !_busy,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: switch (_frequency) {
                      RepeatFrequency.daily => 'Repeat every N days',
                      RepeatFrequency.weekly => 'Repeat every N weeks',
                      RepeatFrequency.monthly => 'Repeat every N months',
                    },
                  ),
                  validator: (value) => _parseInterval(value ?? '') == null
                      ? 'Enter a whole number from 1 to 366.'
                      : null,
                ),
              ],
            ),
          ),
        if (!_locked && _message != null)
          LifeOsNotice(title: 'Task save status', message: _message!),
        if (!_locked && _busy)
          const LifeOsNotice(
            title: 'Saving task',
            message: 'The task and repeat schedule are being saved together.',
            busy: true,
          ),
      ],
    );
  }
}
