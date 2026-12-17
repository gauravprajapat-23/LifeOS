import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart';
import '../../core/database/encrypted_habit_day_reader.dart';
import '../../core/database/encrypted_title_store.dart';
import '../../core/database/planner_schedule_store.dart';
import '../../core/domain/repositories.dart';
import '../../core/security/life_os_crypto_channel.dart';
import '../bootstrap/private_access_runtime.dart';
import '../design/lifeos_screen.dart';

/// Staged source-only dashboard. The composition root must supply an already
/// verified private-access runtime, including existing Keystore approval.
/// This widget neither unlocks a session nor registers any route.
class DailyDashboardPreview extends StatefulWidget {
  const DailyDashboardPreview({
    super.key,
    required this.database,
    required this.crypto,
    required this.access,
    this.clock,
  });

  final LifeOsDatabase database;
  final RecordCrypto crypto;
  final PrivateAccessRuntime access;
  final DateTime Function()? clock;

  @override
  State<DailyDashboardPreview> createState() => _DailyDashboardPreviewState();
}

class _DailyDashboardPreviewState extends State<DailyDashboardPreview> {
  PrivateAccessLease? _lease;
  LocalDay? _day;
  Object? _generation;
  StreamSubscription<DailyTaskSummary>? _planner;
  StreamSubscription<DailyHabitSummary>? _habits;
  DailyTaskSummary? _tasks;
  DailyHabitSummary? _habit;
  bool _plannerUnavailable = false;
  bool _habitUnavailable = false;
  Timer? _midnight;
  Timer? _zoneCheck;

  DateTime _now() => (widget.clock?.call() ?? DateTime.now()).toLocal();

  LocalDay _dayAt(DateTime now) => LocalDay(now.year, now.month, now.day);

  bool get _foreground =>
      WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;

  @override
  void initState() {
    super.initState();
    widget.access.recordChanges.addListener(_refresh);
    _refresh();
  }

  @override
  void didUpdateWidget(covariant DailyDashboardPreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    final accessChanged = !identical(oldWidget.access, widget.access);
    if (accessChanged) {
      oldWidget.access.recordChanges.removeListener(_refresh);
      widget.access.recordChanges.addListener(_refresh);
    }
    if (accessChanged ||
        !identical(oldWidget.database, widget.database) ||
        !identical(oldWidget.crypto, widget.crypto) ||
        !identical(oldWidget.clock, widget.clock)) {
      _clear(); // Never reuse a previous session's lease after rebinding.
      _refresh(force: true);
    }
  }

  void _refresh({bool force = false}) {
    if (!mounted) return;
    if (!_foreground) {
      _clear();
      return;
    }
    PrivateAccessLease? lease = _lease;
    try {
      lease?.requireActive();
    } catch (_) {
      lease = null;
    }
    final PrivateAccessLease activeLease;
    try {
      activeLease = lease ?? widget.access.requireRecordsLease();
    } catch (_) {
      _clear();
      return;
    }
    final now = _now();
    final day = _dayAt(now);
    if (!force && identical(activeLease, _lease) && day == _day) {
      _armMidnight(now);
      return;
    }
    _subscribe(activeLease, day, now);
  }

  void _subscribe(PrivateAccessLease lease, LocalDay day, DateTime now) {
    _disconnect();
    final generation = Object();
    setState(() {
      _lease = lease;
      _day = day;
      _generation = generation;
      _tasks = null;
      _habit = null;
      _plannerUnavailable = false;
      _habitUnavailable = false;
    });

    final tasks = PlannerDueDayRepository(
      PlannerScheduleStore(
        database: widget.database,
        crypto: widget.crypto,
        clock: _now,
      ),
      lease,
    );
    final habits = EncryptedHabitDayReader(
      database: widget.database,
      crypto: widget.crypto,
      lease: lease,
      clock: _now,
    );
    _planner = tasks.watchDay(day).listen((summary) {
      if (!_active(generation, day, lease)) return;
      if (summary.day != day) {
        _sourceUnavailable(generation, day, lease, planner: true);
        return;
      }
      setState(() {
        _tasks = summary;
        _plannerUnavailable = false;
      });
    }, onError: (Object _, StackTrace __) {
      _sourceUnavailable(generation, day, lease, planner: true);
    }, onDone: () {
      _sourceUnavailable(generation, day, lease, planner: true);
    });
    _habits = habits.watchDay(day).listen((summary) {
      if (!_active(generation, day, lease)) return;
      if (summary.day != day) {
        _sourceUnavailable(generation, day, lease, planner: false);
        return;
      }
      setState(() {
        _habit = summary;
        _habitUnavailable = false;
      });
    }, onError: (Object _, StackTrace __) {
      _sourceUnavailable(generation, day, lease, planner: false);
    }, onDone: () {
      _sourceUnavailable(generation, day, lease, planner: false);
    });
    _armMidnight(now);
    // Date/timezone edits while foregrounded can move the next boundary.
    _zoneCheck = Timer.periodic(const Duration(seconds: 30), (_) => _refresh());
  }

  void _armMidnight(DateTime now) {
    _midnight?.cancel();
    final next = DateTime(now.year, now.month, now.day + 1);
    final delay = next.difference(now);
    _midnight = Timer(
      delay.isNegative ? Duration.zero : delay,
      () => _refresh(),
    );
  }

  bool _active(Object generation, LocalDay day, PrivateAccessLease lease) {
    if (!mounted || !identical(_generation, generation)) return false;
    if (!_foreground || _dayAt(_now()) != day) {
      _refresh();
      return false;
    }
    try {
      lease.requireActive();
      return true;
    } catch (_) {
      _clear();
      return false;
    }
  }

  void _sourceUnavailable(
    Object generation,
    LocalDay day,
    PrivateAccessLease lease, {
    required bool planner,
  }) {
    if (!_active(generation, day, lease)) return;
    setState(() {
      if (planner) {
        _tasks = null;
        _plannerUnavailable = true;
      } else {
        _habit = null;
        _habitUnavailable = true;
      }
    });
  }

  void _disconnect() {
    _generation = null;
    _midnight?.cancel();
    _zoneCheck?.cancel();
    _midnight = null;
    _zoneCheck = null;
    final planner = _planner;
    final habits = _habits;
    _planner = null;
    _habits = null;
    if (planner != null) unawaited(planner.cancel());
    if (habits != null) unawaited(habits.cancel());
  }

  void _clear() {
    _disconnect();
    if (_lease == null && _day == null) return;
    setState(() {
      _lease = null;
      _day = null;
      _tasks = null;
      _habit = null;
      _plannerUnavailable = false;
      _habitUnavailable = false;
    });
  }

  @override
  void dispose() {
    widget.access.recordChanges.removeListener(_refresh);
    _disconnect();
    _lease = null;
    _tasks = null;
    _habit = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final day = _day;
    final lease = _lease;
    var canShow = _foreground && day != null && day == _dayAt(_now()) &&
        lease != null;
    if (canShow) {
      try {
        lease!.requireActive();
      } catch (_) {
        canShow = false;
      }
    }
    if (!canShow || day == null) {
      return const LifeOsScreen(
        title: 'Today',
        children: [
          LifeOsNotice(
            title: 'Dashboard unavailable',
            message: 'Daily counts are hidden until a private session is ready.',
          ),
        ],
      );
    }
    final date = DateTime(day.year, day.month, day.day);
    final tasks = _tasks;
    final habits = _habit;
    return LifeOsScreen(
      title: 'Today',
      children: [
        Text(MaterialLocalizations.of(context).formatFullDate(date)),
        const SizedBox(height: 12),
        _card(
          title: 'Planner',
          unavailable: _plannerUnavailable,
          value: tasks == null
              ? null
              : '${tasks.completed} of ${tasks.scheduled} scheduled tasks complete.',
        ),
        const SizedBox(height: 12),
        _card(
          title: 'Habits',
          unavailable: _habitUnavailable,
          value: habits == null
              ? null
              : '${habits.completed} of ${habits.applicable} applicable habits complete.',
        ),
      ],
    );
  }

  Widget _card({
    required String title,
    required bool unavailable,
    required String? value,
  }) {
    if (unavailable) {
      return LifeOsNotice(
        title: title,
        message: 'A complete count is unavailable.',
        action: OutlinedButton(
          onPressed: () => _refresh(force: true),
          child: const Text('Retry'),
        ),
      );
    }
    return LifeOsNotice(
      title: title,
      message: value ?? 'Reading committed records…',
      busy: value == null,
    );
  }
}
