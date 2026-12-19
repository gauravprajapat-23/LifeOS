import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../core/database/encrypted_title_store.dart' show PrivateAccessLease;
import '../../core/database/encrypted_water_log_store.dart';
import '../../core/domain/repositories.dart';
import '../../core/domain/water_tracking.dart';
import '../bootstrap/private_access_runtime.dart';
import '../localization/lifeos_copy_scope.dart';

enum _WaterHistoryState { locked, loading, ready, unavailable, capacity }

/// Staged Water history content for a future protected, scrollable screen.
/// The owner supplies the last local day and an approved private runtime.
/// This panel does not unlock, register a route, or invent a goal or a log.
class WaterHistoryPanel extends StatefulWidget {
  const WaterHistoryPanel({
    super.key,
    required this.access,
    required this.store,
    required this.throughDay,
  });

  final PrivateAccessRuntime access;
  final EncryptedWaterLogStore store;
  final LocalDay throughDay;

  @override
  State<WaterHistoryPanel> createState() => _WaterHistoryPanelState();
}

class _WaterHistoryPanelState extends State<WaterHistoryPanel>
    with WidgetsBindingObserver {
  PrivateAccessLease? _lease;
  List<WaterDaySummary>? _history;
  Object? _request;
  int _days = 7;
  WaterUnit _unit = WaterUnit.millilitres;
  _WaterHistoryState _state = _WaterHistoryState.locked;

  bool get _foreground =>
      WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.access.recordChanges.addListener(_syncAccess);
    _syncAccess();
  }

  @override
  void didUpdateWidget(covariant WaterHistoryPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    final accessChanged = !identical(oldWidget.access, widget.access);
    if (accessChanged) {
      oldWidget.access.recordChanges.removeListener(_syncAccess);
      widget.access.recordChanges.addListener(_syncAccess);
    }
    if (accessChanged ||
        !identical(oldWidget.store, widget.store) ||
        oldWidget.throughDay != widget.throughDay) {
      _clear();
      _syncAccess();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) => _syncAccess();

  PrivateAccessLease? _approved() {
    if (!_foreground) return null;
    try {
      return widget.access.requireRecordsLease();
    } catch (_) {
      return null;
    }
  }

  void _syncAccess() {
    if (!mounted) return;
    final next = _approved();
    if (identical(next, _lease)) return;
    _clear();
    if (next != null) _load(next);
  }

  void _clear() {
    setState(() {
      _request = null;
      _lease = null;
      _history = null;
      _state = _WaterHistoryState.locked;
    });
  }

  DayRange _window() {
    final end = widget.throughDay;
    // UTC is used only to walk calendar labels, never to re-bucket logs.
    final start = DateTime.utc(
      end.year,
      end.month,
      end.day,
    ).subtract(Duration(days: _days - 1));
    return DayRange(
      start.year < 1
          ? LocalDay(1, 1, 1)
          : LocalDay(start.year, start.month, start.day),
      end,
    );
  }

  void _load(PrivateAccessLease lease) {
    final request = Object();
    final window = _window();
    final store = widget.store;
    setState(() {
      _lease = lease;
      _request = request;
      _history = null;
      _state = _WaterHistoryState.loading;
    });
    unawaited(_read(store, lease, window, request));
  }

  Future<void> _read(
    EncryptedWaterLogStore store,
    PrivateAccessLease lease,
    DayRange window,
    Object request,
  ) async {
    var next = _WaterHistoryState.unavailable;
    List<WaterDaySummary>? rows;
    try {
      rows = await store.readHistory(
        lease,
        window: window,
        userGoals: const {},
      );
      next = _WaterHistoryState.ready;
    } on WaterHistoryCapacityExceeded {
      next = _WaterHistoryState.capacity;
    } catch (_) {
      // An inaccessible or damaged row never produces an empty total.
    }
    if (!mounted || !identical(request, _request)) return;
    if (!identical(lease, _approved())) {
      _syncAccess();
      return;
    }
    setState(() {
      _request = null;
      _history = rows;
      _state = next;
    });
  }

  void _refresh({int? days}) {
    final lease = _approved();
    if (lease == null || !identical(lease, _lease)) {
      _syncAccess();
      return;
    }
    if (_request != null) return;
    if (days != null) _days = days;
    _load(lease);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.access.recordChanges.removeListener(_syncAccess);
    _request = null;
    _lease = null;
    _history = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hindi = LifeOsCopyScope.usesHindi(context);
    String copy(String en, String hi) => hindi ? hi : en;
    final state = _lease != null && identical(_lease, _approved())
        ? _state
        : _WaterHistoryState.locked;
    final message = switch (state) {
      _WaterHistoryState.locked => copy(
        'Water history is locked.',
        'पानी की एंट्री का इतिहास लॉक है।',
      ),
      _WaterHistoryState.loading => copy(
        'Loading water history…',
        'पानी की एंट्री का इतिहास खुल रहा है…',
      ),
      _WaterHistoryState.unavailable => copy(
        'Water history could not be verified.',
        'पानी की एंट्री की पुष्टि नहीं हो सकी।',
      ),
      _WaterHistoryState.capacity => copy(
        'There are too many stored entries to verify this history. No totals are shown.',
        'इतिहास की पुष्टि के लिए बहुत ज़्यादा एंट्री हैं। कुल मात्रा नहीं दिखाई गई है।',
      ),
      _WaterHistoryState.ready => null,
    };
    final busy = state == _WaterHistoryState.loading;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(
            copy('Water history', 'पानी की एंट्री का इतिहास'),
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        if (message != null) Semantics(liveRegion: true, child: Text(message)),
        if (busy) const LinearProgressIndicator(),
        if (state != _WaterHistoryState.locked)
          Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (final days in [7, 30])
                ChoiceChip(
                  label: Text(copy('$days days', '$days दिन')),
                  selected: days == _days,
                  onSelected: busy
                      ? null
                      : (selected) {
                          if (selected && days != _days) _refresh(days: days);
                        },
                ),
              if (state == _WaterHistoryState.ready)
                for (final unit in WaterUnit.values)
                  ChoiceChip(
                    label: Text(unit == WaterUnit.millilitres ? 'mL' : 'L'),
                    selected: unit == _unit,
                    onSelected: (selected) {
                      if (selected) setState(() => _unit = unit);
                    },
                  ),
              OutlinedButton(
                onPressed: busy ? null : () => _refresh(),
                child: Text(
                  state == _WaterHistoryState.ready
                      ? copy('Refresh', 'दोबारा देखें')
                      : copy('Retry', 'फिर कोशिश करें'),
                ),
              ),
            ],
          ),
        if (state == _WaterHistoryState.ready)
          for (final day in _history!.reversed)
            ListTile(
              title: Text(day.day.iso8601),
              subtitle: Text(
                day.loggedMillilitres == null
                    ? copy('No entry recorded', 'कोई एंट्री दर्ज नहीं है')
                    : '${formatWaterMillilitres(day.loggedMillilitres!, _unit)} '
                          '${_unit == WaterUnit.millilitres ? 'mL' : 'L'}',
              ),
            ),
      ],
    );
  }
}
