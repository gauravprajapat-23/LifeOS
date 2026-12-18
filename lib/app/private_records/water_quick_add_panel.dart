import 'package:material_ui/material_ui.dart';

import '../../core/domain/repositories.dart';
import '../../core/domain/water_tracking.dart';
import 'water_quick_add_controller.dart';

/// Staged private content, not a route. Its owner retains the controller
/// across screen closures/relock so an ambiguous write is not lost when
/// this short-lived widget is disposed. No goal or suggested quantity.
class WaterQuickAddPanel extends StatefulWidget {
  const WaterQuickAddPanel({
    super.key,
    required this.controller,
    required this.recordedDay,
    required this.requestUnlock,
  });

  final WaterQuickAddController controller;

  /// Invoked once at submission; pass the current recorded local day.
  final LocalDay Function() recordedDay;

  /// The caller performs runtime-approved authentication. This widget
  /// never creates credentials, opens routes or grants a lease itself.
  final Future<void> Function() requestUnlock;

  @override
  State<WaterQuickAddPanel> createState() => _WaterQuickAddPanelState();
}

class _WaterQuickAddPanelState extends State<WaterQuickAddPanel>
    with WidgetsBindingObserver {
  final _amount = TextEditingController();
  final _focus = FocusNode();
  WaterUnit _unit = WaterUnit.millilitres;
  bool _unlocking = false;
  bool _foreground = false;

  WaterQuickAddController get _controller => widget.controller;

  @override
  void initState() {
    super.initState();
    final binding = WidgetsBinding.instance;
    _foreground = binding.lifecycleState == AppLifecycleState.resumed;
    binding.addObserver(this);
    _controller.addListener(_onControllerChanged);
    _observeExistingApproval();
  }

  @override
  void didUpdateWidget(covariant WaterQuickAddPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(widget.controller, oldWidget.controller)) {
      oldWidget.controller.removeListener(_onControllerChanged);
      _forgetInput();
      _controller.addListener(_onControllerChanged);
      _observeExistingApproval();
    }
  }

  void _observeExistingApproval() {
    final controller = _controller;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _foreground && identical(controller, _controller)) {
        controller.bindUnlockedSession();
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final foreground = state == AppLifecycleState.resumed;
    if (foreground == _foreground) return;
    if (!foreground) _forgetInput();
    setState(() => _foreground = foreground);
    if (foreground) _observeExistingApproval();
  }

  void _forgetInput() {
    _focus.unfocus();
    _amount.clear();
  }

  void _onControllerChanged() {
    if (!mounted) return;
    if (_controller.state == WaterQuickAddState.locked ||
        _controller.hasUnconfirmedEntry ||
        _controller.state == WaterQuickAddState.saved) {
      _forgetInput();
    }
    setState(() {});
  }

  bool get _canAdd =>
      _foreground &&
      !_unlocking &&
      _controller.state != WaterQuickAddState.locked &&
      !_controller.isBusy &&
      !_controller.hasUnconfirmedEntry;

  Future<void> _unlock() async {
    if (!_foreground || _unlocking || _controller.isBusy) return;
    final controller = _controller;
    _forgetInput();
    setState(() => _unlocking = true);
    try {
      await widget.requestUnlock();
    } catch (_) {
      // The authorization surface owns error details. Stay locked here.
      return;
    } finally {
      if (mounted) setState(() => _unlocking = false);
    }
    if (mounted && _foreground && identical(controller, _controller)) {
      controller.bindUnlockedSession();
    }
  }

  Future<void> _add() async {
    if (!_canAdd) return;
    await _controller.add(
      amount: _amount.text,
      unit: _unit,
      recordedDay: widget.recordedDay(),
    );
  }

  void _switchUnit(WaterUnit unit) {
    if (!_canAdd || unit == _unit) return;
    var equivalent = '';
    if (_amount.text.isNotEmpty) {
      try {
        equivalent = WaterAmount.parse(_amount.text, _unit).inUnit(unit);
      } on FormatException {
        // Invalid input cannot be converted or silently reinterpreted.
      }
    }
    _amount.text = equivalent;
    setState(() => _unit = unit);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.removeListener(_onControllerChanged);
    _focus.dispose();
    _amount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    if (!_foreground || controller.state == WaterQuickAddState.locked) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Water entry is locked.'),
          if (_foreground)
            OutlinedButton(
              onPressed: _unlocking || controller.isBusy ? null : _unlock,
              child: Text(_unlocking ? 'Unlocking…' : 'Unlock water entry'),
            ),
        ],
      );
    }

    final status = switch (controller.state) {
      WaterQuickAddState.locked || WaterQuickAddState.ready => null,
      WaterQuickAddState.invalidAmount =>
        'Enter a positive amount: whole mL or litres with up to 3 decimal places.',
      WaterQuickAddState.unavailable =>
        'Could not prepare a new entry. You can try again.',
      WaterQuickAddState.saving => 'Saving water entry…',
      WaterQuickAddState.unconfirmed =>
        'The previous save is unconfirmed. Check it before adding another.',
      WaterQuickAddState.conflictingEntry =>
        'The previous entry could not be matched. Check it before adding another.',
      WaterQuickAddState.checking => 'Checking the previous entry…',
      WaterQuickAddState.saved => 'Water entry saved.',
      WaterQuickAddState.existingEntry =>
        'An entry exists for the previous attempt. Check your history before adding another.',
      WaterQuickAddState.notRecorded =>
        'No entry was found for the previous attempt. You can add it again.',
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Log water', style: Theme.of(context).textTheme.titleMedium),
        if (status != null)
          Semantics(liveRegion: true, child: Text(status)),
        if (!controller.hasUnconfirmedEntry && !controller.isBusy) ...[
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final unit in WaterUnit.values)
                ChoiceChip(
                  label: Text(unit == WaterUnit.millilitres ? 'mL' : 'Litres'),
                  selected: _unit == unit,
                  onSelected: _canAdd ? (_) => _switchUnit(unit) : null,
                ),
            ],
          ),
          TextField(
            controller: _amount,
            focusNode: _focus,
            enabled: _canAdd,
            keyboardType: TextInputType.numberWithOptions(
              decimal: _unit == WaterUnit.litres,
            ),
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _add(),
            autocorrect: false,
            enableSuggestions: false,
            enableIMEPersonalizedLearning: false,
            maxLength: 8,
            decoration: InputDecoration(
              labelText: _unit == WaterUnit.millilitres
                  ? 'Amount in millilitres'
                  : 'Amount in litres',
              helperText: _unit == WaterUnit.litres
                  ? 'Use a decimal point for fractions of a litre.'
                  : null,
            ),
          ),
          FilledButton(
            onPressed: _canAdd ? _add : null,
            child: const Text('Save entry'),
          ),
        ],
        if (controller.hasUnconfirmedEntry)
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              OutlinedButton(
                onPressed: controller.isBusy ? null : controller.checkPending,
                child: const Text('Check previous entry'),
              ),
              if (controller.canRetry)
                OutlinedButton(
                  onPressed: controller.retry,
                  child: const Text('Retry same entry'),
                ),
            ],
          ),
      ],
    );
  }
}
