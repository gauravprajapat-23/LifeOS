import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../core/domain/recorded_sleep_duration.dart';
import '../../core/domain/repositories.dart';
import 'manual_sleep_endpoint.dart';
import 'sleep_entry_controller.dart';

/// Staged private content, not a navigation destination. The owner retains the
/// controller across screen closures/relock for uncertain-save recovery, and
/// supplies the existing authenticated unlock operation and opaque ID source.
class SleepEntryPanel extends StatefulWidget {
  const SleepEntryPanel({
    super.key,
    required this.controller,
    required this.newOpaqueId,
    required this.requestUnlock,
  });

  final SleepEntryController controller;
  final RecordId Function() newOpaqueId;
  final Future<void> Function() requestUnlock;

  @override
  State<SleepEntryPanel> createState() => _SleepEntryPanelState();
}

class _SleepEntryPanelState extends State<SleepEntryPanel>
    with WidgetsBindingObserver {
  final _start = TextEditingController();
  final _end = TextEditingController();
  final _startFocus = FocusNode();
  final _endFocus = FocusNode();
  SleepSessionKind _kind = SleepSessionKind.main;
  bool _foreground = false;
  bool _unlocking = false;
  String? _inputMessage;

  SleepEntryController get _entry => widget.controller;

  @override
  void initState() {
    super.initState();
    final binding = WidgetsBinding.instance;
    _foreground = binding.lifecycleState == AppLifecycleState.resumed;
    binding.addObserver(this);
    _subscribe(_entry);
  }

  void _subscribe(SleepEntryController controller) {
    controller.addListener(_onEntryChanged);
    controller.accessChanges.addListener(_onEntryChanged);
  }

  void _unsubscribe(SleepEntryController controller) {
    controller.accessChanges.removeListener(_onEntryChanged);
    controller.removeListener(_onEntryChanged);
  }

  @override
  void didUpdateWidget(covariant SleepEntryPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.controller, _entry)) {
      _unsubscribe(oldWidget.controller);
      _forgetInput();
      _inputMessage = null;
      _subscribe(_entry);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final foreground = state == AppLifecycleState.resumed;
    if (_foreground == foreground) return;
    if (!foreground) {
      _forgetInput();
      _inputMessage = null;
    }
    setState(() => _foreground = foreground);
  }

  void _forgetInput() {
    _startFocus.unfocus();
    _endFocus.unfocus();
    _start.clear();
    _end.clear();
    _kind = SleepSessionKind.main;
  }

  void _onEntryChanged() {
    if (!mounted) return;
    if (!_entry.hasApprovedAccess || _entry.status == SleepEntryStatus.saving) {
      _forgetInput();
      _inputMessage = null;
    }
    setState(() {});
  }

  Future<void> _unlock() async {
    if (!_foreground || _unlocking) return;
    _forgetInput();
    setState(() => _unlocking = true);
    try {
      await widget.requestUnlock();
    } catch (_) {
      // The composition owner handles authentication errors without details.
    } finally {
      if (mounted) setState(() => _unlocking = false);
    }
  }

  void _submit() {
    final entry = _entry;
    if (!_foreground || _unlocking || !entry.canStartEntry) return;
    setState(() => _inputMessage = null);
    final ManualSleepEndpoint start;
    final ManualSleepEndpoint end;
    try {
      start = ManualSleepEndpoint.parse(_start.text);
      end = ManualSleepEndpoint.parse(_end.text);
    } on FormatException {
      setState(
        () => _inputMessage =
            'Enter a valid date, time, and UTC offset for both times.',
      );
      return;
    }
    if (!end.utc.isAfter(start.utc)) {
      setState(
        () => _inputMessage =
            'The end must be after the start, including their UTC offsets.',
      );
      return;
    }
    try {
      entry.stage(
        id: widget.newOpaqueId(),
        startedUtc: start.utc,
        endedUtc: end.utc,
        startZone: start.zone,
        endZone: end.zone,
        kind: _kind,
      );
    } catch (_) {
      _reportPreparationFailure(entry);
      return;
    }
    // The panel does not keep the typed values alive in an async frame.
    unawaited(_save(entry));
  }

  Future<void> _save(SleepEntryController entry) async {
    try {
      await entry.save();
    } catch (_) {
      if (mounted &&
          identical(_entry, entry) &&
          _foreground &&
          entry.hasApprovedAccess) {
        setState(() => _inputMessage = 'Could not confirm the save.');
      }
    }
  }

  void _reportPreparationFailure(SleepEntryController entry) {
    if (mounted &&
        identical(_entry, entry) &&
        _foreground &&
        entry.hasApprovedAccess) {
      setState(() => _inputMessage = 'Could not prepare this entry.');
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _unsubscribe(_entry);
    _startFocus.dispose();
    _endFocus.dispose();
    _start.dispose();
    _end.dispose();
    super.dispose();
  }

  Widget _endpoint(
    String label,
    TextEditingController text,
    FocusNode focus,
    bool enabled,
  ) => TextField(
    controller: text,
    focusNode: focus,
    enabled: enabled,
    maxLength: 23,
    autocorrect: false,
    enableSuggestions: false,
    enableIMEPersonalizedLearning: false,
    decoration: InputDecoration(
      labelText: label,
      hintText: 'YYYY-MM-DD HH:mm ±HH:mm',
    ),
  );

  @override
  Widget build(BuildContext context) {
    final entry = _entry;
    final title = Text(
      'Log sleep',
      style: Theme.of(context).textTheme.titleMedium,
    );
    if (!_foreground || _unlocking || !entry.hasApprovedAccess) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          title,
          const Text('Sleep entry is locked.'),
          if (_foreground)
            OutlinedButton(
              onPressed: _unlocking ? null : _unlock,
              child: Text(_unlocking ? 'Unlocking…' : 'Unlock sleep entry'),
            ),
        ],
      );
    }

    final status = entry.status;
    final message = switch (status) {
      SleepEntryStatus.idle ||
      SleepEntryStatus.staged ||
      SleepEntryStatus.locked => null,
      SleepEntryStatus.saving => 'Saving sleep entry…',
      SleepEntryStatus.saved => 'Sleep entry saved.',
      SleepEntryStatus.retryRequired =>
        'The save is unconfirmed. Retry the same entry before adding another.',
      SleepEntryStatus.conflict => 'This time overlaps a saved entry, or the entry already differs. Check Sleep history.',
      SleepEntryStatus.capacity => 'The current Sleep history limit was reached. This entry was not added.',
      SleepEntryStatus.reconciliationRequired =>
        'The previous save is unconfirmed. Check it before adding another.',
      SleepEntryStatus.reconciling => 'Checking the previous entry…',
      SleepEntryStatus.recordFound =>
        'A saved entry was found. Check Sleep history before adding it again.',
      SleepEntryStatus.recordAbsent => 'No saved entry was found for the previous attempt. You can enter it again.',
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        title,
        if (message != null) Semantics(liveRegion: true, child: Text(message)),
        if (_inputMessage != null)
          Semantics(liveRegion: true, child: Text(_inputMessage!)),
        if (entry.canStartEntry) ...[
          const Text(
            'Use 24-hour time with the UTC offset at each endpoint, for example '
            '2026-12-18 23:15 +05:30. The offsets may differ.',
          ),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final option in SleepSessionKind.values)
                ChoiceChip(
                  label: Text(
                    option == SleepSessionKind.main ? 'Main sleep' : 'Nap',
                  ),
                  selected: _kind == option,
                  onSelected: (selected) {
                    if (selected) setState(() => _kind = option);
                  },
                ),
            ],
          ),
          _endpoint('Start', _start, _startFocus, true),
          _endpoint('End', _end, _endFocus, true),
          FilledButton(
            onPressed: _submit,
            child: const Text('Save sleep entry'),
          ),
        ],
        if (status == SleepEntryStatus.retryRequired)
          OutlinedButton(
            onPressed: entry.isBusy ? null : entry.save,
            child: const Text('Retry same entry'),
          ),
        if (status == SleepEntryStatus.reconciliationRequired)
          OutlinedButton(
            onPressed: entry.isBusy ? null : entry.reconcilePending,
            child: const Text('Check previous entry'),
          ),
      ],
    );
  }
}
