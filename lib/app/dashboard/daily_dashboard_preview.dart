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
import '../localization/lifeos_copy_scope.dart';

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
  Object? _plannerGeneration;
  Object? _habitGeneration;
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

    _watchPlanner(generation, day, lease);
    _watchHabits(generation, day, lease);
    _armMidnight(now);
    // Date/timezone edits while foregrounded can move the next boundary.
    _zoneCheck = Timer.periodic(const Duration(seconds: 30), (_) => _refresh());
  }

  // Retrying a source supersedes its callbacks without resetting the other
  // card, the viewed day, or the approved private session.
  void _watchPlanner(
    Object generation,
    LocalDay day,
    PrivateAccessLease lease,
  ) {
    final source = Object();
    _plannerGeneration = source;
    final previous = _planner;
    _planner = null;
    if (previous != null) unawaited(previous.cancel());

    final tasks = PlannerDueDayRepository(
      PlannerScheduleStore(
        database: widget.database,
        crypto: widget.crypto,
        clock: _now,
      ),
      lease,
    );
    _planner = _listen<DailyTaskSummary>(
      tasks.watchDay(day),
      generation,
      source,
      day,
      lease,
      planner: true,
      dayOf: (summary) => summary.day,
      receive: (summary) {
        _tasks = summary;
        _plannerUnavailable = false;
      },
    );
  }

  void _watchHabits(Object generation, LocalDay day, PrivateAccessLease lease) {
    final source = Object();
    _habitGeneration = source;
    final previous = _habits;
    _habits = null;
    if (previous != null) unawaited(previous.cancel());

    final habits = EncryptedHabitDayReader(
      database: widget.database,
      crypto: widget.crypto,
      lease: lease,
      clock: _now,
    );
    _habits = _listen<DailyHabitSummary>(
      habits.watchDay(day),
      generation,
      source,
      day,
      lease,
      planner: false,
      dayOf: (summary) => summary.day,
      receive: (summary) {
        _habit = summary;
        _habitUnavailable = false;
      },
    );
  }

  StreamSubscription<T> _listen<T>(
    Stream<T> stream,
    Object generation,
    Object source,
    LocalDay day,
    PrivateAccessLease lease, {
    required bool planner,
    required LocalDay Function(T) dayOf,
    required void Function(T) receive,
  }) {
    bool sourceCurrent() =>
        identical(planner ? _plannerGeneration : _habitGeneration, source) &&
        _active(generation, day, lease);
    void unavailable() {
      if (!sourceCurrent()) return;
      if (planner ? _plannerUnavailable : _habitUnavailable) return;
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

    return stream.listen(
      (summary) {
        if (!sourceCurrent()) return;
        if (dayOf(summary) != day) {
          unavailable();
          return;
        }
        setState(() => receive(summary));
      },
      onError: (Object _, StackTrace __) => unavailable(),
      onDone: unavailable,
    );
  }

  void _retry(
    Object generation,
    LocalDay day,
    PrivateAccessLease lease, {
    required bool planner,
  }) {
    if (!_active(generation, day, lease)) return;
    if (planner ? !_plannerUnavailable : !_habitUnavailable) return;
    setState(() {
      if (planner) {
        _plannerUnavailable = false;
      } else {
        _habitUnavailable = false;
      }
    });
    if (planner) {
      _watchPlanner(generation, day, lease);
    } else {
      _watchHabits(generation, day, lease);
    }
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

  void _disconnect() {
    _generation = null;
    _plannerGeneration = null;
    _habitGeneration = null;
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
    final hindi = LifeOsCopyScope.usesHindi(context);
    String copy(String en, String hi) => hindi ? hi : en;

    final title = copy('Today', 'आज');
    final day = _day;
    final lease = _lease;
    final generation = _generation;
    if (_foreground &&
        day != null &&
        lease != null &&
        generation != null &&
        day == _dayAt(_now())) {
      var approved = true;
      try {
        lease.requireActive();
      } catch (_) {
        approved = false;
      }
      if (approved) {
        final date = DateTime(day.year, day.month, day.day);
        final tasks = _tasks;
        final habits = _habit;
        return LifeOsScreen(
          title: title,
          children: [
            Text(MaterialLocalizations.of(context).formatFullDate(date)),
            const SizedBox(height: 12),
            _card(
              title: copy('Planner', 'कार्य योजना'),
              unavailable: _plannerUnavailable,
              value: tasks == null
                  ? null
                  : copy(
                      '${tasks.completed} of ${tasks.scheduled} scheduled tasks complete.',
                      '${tasks.scheduled} में से ${tasks.completed} तय काम पूरे।',
                    ),
              failure: copy(
                'A complete task count is unavailable.',
                'सभी कामों की गिनती उपलब्ध नहीं है।',
              ),
              loading: copy(
                'Reading saved tasks…',
                'सेव किए गए काम पढ़ रहे हैं…',
              ),
              retryLabel: copy('Retry tasks', 'काम फिर से लोड करें'),
              retry: () => _retry(generation, day, lease, planner: true),
            ),
            const SizedBox(height: 12),
            _card(
              title: copy('Habits', 'आदतें'),
              unavailable: _habitUnavailable,
              value: habits == null
                  ? null
                  : copy(
                      '${habits.completed} of ${habits.applicable} applicable habits complete.',
                      'आज की ${habits.applicable} में से ${habits.completed} आदतें पूरी।',
                    ),
              failure: copy(
                'A complete habit count is unavailable.',
                'सभी आदतों की गिनती उपलब्ध नहीं है।',
              ),
              loading: copy(
                'Reading saved habits…',
                'सेव की गई आदतें पढ़ रहे हैं…',
              ),
              retryLabel: copy('Retry habits', 'आदतें फिर से लोड करें'),
              retry: () => _retry(generation, day, lease, planner: false),
            ),
          ],
        );
      }
    }

    return LifeOsScreen(
      title: title,
      children: [
        LifeOsNotice(
          title: copy('Dashboard unavailable', 'डैशबोर्ड उपलब्ध नहीं है'),
          message: copy(
            'Daily counts are hidden until a private session is ready.',
            'निजी सत्र तैयार होने तक आज की गिनती नहीं दिखेगी।',
          ),
        ),
      ],
    );
  }

  Widget _card({
    required String title,
    required bool unavailable,
    required String? value,
    required String failure,
    required String loading,
    required String retryLabel,
    required VoidCallback retry,
  }) {
    if (unavailable) {
      return LifeOsNotice(
        title: title,
        message: failure,
        action: OutlinedButton(onPressed: retry, child: Text(retryLabel)),
      );
    }
    return LifeOsNotice(
      title: title,
      message: value ?? loading,
      busy: value == null,
    );
  }
}
