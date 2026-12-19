import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/app/private_records/task_schedule_creation_form.dart';
import 'package:lifeos/app/private_records/task_schedule_edit_form.dart';
import 'package:lifeos/core/domain/reminder_command_runner.dart';
import 'package:lifeos/core/domain/reminder_reconciliation.dart';

void main() {
  test('inactive Planner forms compile as stateful widgets', () {
    expect(
      _statefulWidgetType<TaskScheduleCreationForm>(),
      TaskScheduleCreationForm,
    );
    expect(_statefulWidgetType<TaskScheduleEditForm>(), TaskScheduleEditForm);
  });

  test(
    'stale reminder plan exits without writes or platform dispatch',
    () async {
      final plan = reconcileReminders(
        nowEpochMs: 1,
        snapshotGeneration: 2,
        platformEpoch: 3,
        notificationsGranted: false,
        exactAlarmsGranted: false,
        desired: const [],
        owned: [
          ReminderRegistration(
            notificationId: 1,
            revision: 1,
            fireAtEpochMs: 2,
            platformEpoch: 3,
            precision: ReminderPrecision.inexact,
          ),
        ],
      );
      expect(plan.cancel, [1]);

      final ports = _NoMutationPorts();
      final run = await ReminderCommandRunner(
        journal: ports,
        driver: ports,
      ).apply(plan);
      expect(run.state, ReminderCommandRunState.stale);
      expect(run.acknowledged, 0);
    },
  );
}

// The type bound forces both intentionally unrouted widgets through host
// compilation and ensures neither is accidentally replaced by a stub type.
Type _statefulWidgetType<T extends StatefulWidget>() => T;

class _NoMutationPorts
    implements ReminderCommandJournal, ReminderCommandDriver {
  @override
  Future<T> exclusively<T>(Future<T> Function() run) => run();

  @override
  Future<ReminderRevisionFence> readFence() async =>
      const ReminderRevisionFence(generation: 4, platformEpoch: 3);

  @override
  Future<ReminderPreparation> prepare(ReminderCommand command) =>
      throw StateError('Stale plan must not prepare a write');

  @override
  Future<void> markNotDispatched(ReminderCommand command) =>
      throw StateError('Stale plan must not mutate the journal');

  @override
  Future<void> recordApplied(ReminderCommand command) =>
      throw StateError('Stale plan must not acknowledge a write');

  @override
  Future<void> cancelOwned(int notificationId) =>
      throw StateError('Stale plan must not cancel an alarm');

  @override
  Future<void> replaceOwned(ReminderRegistration registration) =>
      throw StateError('Stale plan must not register an alarm');
}
