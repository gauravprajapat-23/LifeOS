import 'package:material_ui/material_ui.dart';

import '../../core/database/habit_quick_log_action.dart';
import '../../core/domain/habit_progress.dart';
import '../design/lifeos_screen.dart';

/// Inactive Habit observation form. Its attempt must come from the
/// authenticated quick-log action. The form never generates a replacement
/// attempt or record ID, edits a prior entry, or registers a route.
class HabitQuickLogForm extends StatefulWidget {
  const HabitQuickLogForm({
    super.key,
    required this.attempt,
    required this.leaseChanges,
    required this.onSaved,
  });

  final HabitQuickLogAttempt attempt;
  final Listenable leaseChanges;
  final VoidCallback onSaved;

  @override
  State<HabitQuickLogForm> createState() => _HabitQuickLogFormState();
}

class _HabitQuickLogFormState extends State<HabitQuickLogForm>
    with WidgetsBindingObserver {
  final _input = TextEditingController();
  final _focus = FocusNode();
  int? _binary;
  HabitTarget? _target;
  String? _notice;
  bool _locked = false;
  bool _busy = false;
  bool _finished = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.leaseChanges.addListener(_checkAccess);
    _checkAccess();
  }

  @override
  void didUpdateWidget(covariant HabitQuickLogForm oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.leaseChanges, widget.leaseChanges)) {
      oldWidget.leaseChanges.removeListener(_checkAccess);
      widget.leaseChanges.addListener(_checkAccess);
      _lock();
    }
    if (!identical(oldWidget.attempt, widget.attempt)) {
      // A fresh day, habit or lease needs a new editor instance.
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
      final active = widget.attempt.target;
      if (!_finished) _target = active;
      return true;
    } catch (_) {
      _lock();
      return false;
    }
  }

  void _clear() {
    _focus.unfocus();
    _input.clear();
    _binary = null;
    _target = null;
  }

  void _lock() {
    if (!mounted || _locked) return;
    _clear();
    setState(() {
      _locked = true;
      _notice = null;
    });
  }

  static const _maxExactInt = 9007199254740991;

  Future<void> _save() async {
    if (_busy || _finished || !_checkAccess()) return;
    final target = _target!;
    final int? observed;
    if (target.measure == HabitMeasure.binary) {
      observed = _binary;
    } else {
      final raw = _input.text.trim();
      if (raw.isEmpty) {
        observed = null;
      } else {
        final match = RegExp(r'^[0-9]{1,16}$').firstMatch(raw);
        final value = match?.end == raw.length ? int.tryParse(raw) : null;
        if (value == null || value > _maxExactInt) {
          setState(() => _notice = 'Enter a non-negative whole number.');
          return;
        }
        observed = value;
      }
    }
    if (observed == null) {
      setState(
        () => _notice = target.measure == HabitMeasure.binary
            ? 'Choose Yes or No. Nothing was recorded.'
            : 'Enter an observed amount. Enter 0 only if you observed zero.',
      );
      return;
    }

    setState(() {
      _busy = true;
      _notice = null;
    });

    final HabitQuickLogResult result;
    try {
      result = await widget.attempt.submit(observed);
    } catch (_) {
      if (!mounted || !_checkAccess()) return;
      _clear();
      setState(() {
        _busy = false;
        _finished = true;
        _notice = 'The save could not be confirmed. Reopen the habit before retrying.';
      });
      return;
    }
    if (!mounted || !_checkAccess()) return;
    if (result == HabitQuickLogResult.accessLost ||
        result == HabitQuickLogResult.savedWhileLocked) {
      _lock();
      return;
    }
    final retryable =
        result == HabitQuickLogResult.missingObservation ||
        result == HabitQuickLogResult.invalidObservation;
    if (!retryable) _clear();
    setState(() {
      _busy = false;
      _finished = !retryable;
      _notice = switch (result) {
        HabitQuickLogResult.saved => 'Observation saved.',
        HabitQuickLogResult.missingObservation => 'Enter an observation first.',
        HabitQuickLogResult.invalidObservation =>
          'Enter a value that matches this habit’s observation format.',
        HabitQuickLogResult.reloadRequired => 'The schedule or observation changed. Reopen the habit before retrying.',
        HabitQuickLogResult.outcomeNeedsReload =>
          'The save could not be confirmed. Reopen the habit before retrying.',
        HabitQuickLogResult.accessLost ||
        HabitQuickLogResult.savedWhileLocked => null,
      };
    });
    if (result == HabitQuickLogResult.saved) widget.onSaved();
  }

  @override
  void dispose() {
    widget.leaseChanges.removeListener(_checkAccess);
    WidgetsBinding.instance.removeObserver(this);
    _focus.dispose();
    _input.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final target = _target;
    if (_locked) {
      return const LifeOsScreen(
        title: 'Record a habit',
        children: [
          LifeOsNotice(
            title: 'Habit logging locked',
            message:
                'Reopen the habit to check the observation before retrying.',
          ),
        ],
      );
    }
    return LifeOsScreen(
      title: 'Record a habit',
      children: [
        if (target != null && !_finished) ...[
          Semantics(
            header: true,
            child: Text('Observation for ${widget.attempt.day.iso8601}'),
          ),
          const SizedBox(height: 12),
          if (target.measure == HabitMeasure.binary) ...[
            const Text('Did you do this habit?'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final value in const [1, 0])
                  ChoiceChip(
                    selected: _binary == value,
                    label: Text(value == 1 ? 'Yes' : 'No'),
                    onSelected: _busy
                        ? null
                        : (selected) {
                            setState(() => _binary = selected ? value : null);
                          },
                  ),
              ],
            ),
          ] else ...[
            Text(switch (target.measure) {
              HabitMeasure.atLeast => 'Goal: at least ${target.target}.',
              HabitMeasure.atMost => 'Limit: at most ${target.target}.',
              HabitMeasure.binary => '',
            }),
            const Text(
              'Record what you observed, even if you did not meet the target.',
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _input,
              focusNode: _focus,
              enabled: !_busy,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Observed amount'),
            ),
          ],
        ],
        if (_notice != null)
          LifeOsNotice(title: 'Habit log status', message: _notice!),
        if (_busy)
          const LifeOsNotice(
            title: 'Saving observation',
            message: 'Please wait.',
            busy: true,
          ),
      ],
      actions: [
        if (target != null && !_finished)
          FilledButton(
            onPressed: _busy ? null : _save,
            child: const Text('Save observation'),
          ),
      ],
    );
  }
}
