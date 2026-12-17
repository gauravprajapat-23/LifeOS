import 'reminder_reconciliation.dart';

final class ReminderRevisionFence {
  const ReminderRevisionFence({
    required this.generation,
    required this.platformEpoch,
  });

  final int generation;
  final int platformEpoch;

  bool matches(ReminderRevisionFence other) =>
      generation == other.generation && platformEpoch == other.platformEpoch;
}

/// An intent contains only owned OS routing metadata, never a reminder
/// title, note, contact, balance, document name or record identifier.
final class ReminderCommand {
  const ReminderCommand._({
    required this.fence,
    required this.notificationId,
    required this.replacement,
  });

  final ReminderRevisionFence fence;
  final int notificationId;
  final ReminderRegistration? replacement;

  bool get isCancellation => replacement == null;

  /// Stable identity for the durable intent. Rescheduling the same reminder
  /// still uses one OS identity (notificationId), not this journal key.
  String get journalKey {
    final target = replacement;
    return target == null
        ? 'cancel:${fence.platformEpoch}:${fence.generation}:$notificationId'
        : 'replace:${fence.platformEpoch}:${fence.generation}:$notificationId:'
          '${target.revision}:${target.fireAtEpochMs}:${target.precision.name}';
  }
}

enum ReminderPreparation { prepared, alreadyApplied, stale, recoveryNeeded }

abstract interface class ReminderCommandJournal {
  /// Acquire the same coordinator lock for all scheduler runs, including
  /// startup recovery. The production implementation must serialize all
  /// writers that can issue OS commands for the same app namespace.
  Future<T> exclusively<T>(Future<T> Function() run);

  Future<ReminderRevisionFence> readFence();

  /// Atomically compare the durable generation/epoch and record the intent.
  /// For replacements reserve the ID before calling the OS; cancellations
  /// must already be owned. Reject conflicting unresolved attempts for the
  /// same ID with recoveryNeeded. The same intent may be safely resumed.
  Future<ReminderPreparation> prepare(ReminderCommand command);

  /// Only use when the driver was not called for this prepared attempt. Keep
  /// any earlier ambiguous attempts reserved rather than dropping ownership.
  Future<void> markNotDispatched(ReminderCommand command);

  /// Durable acknowledgement of the exact prepared intent's applied OS
  /// mutation. Record the resulting observation even when the desired
  /// generation changed meanwhile; do not overwrite newer desired state.
  Future<void> recordApplied(ReminderCommand command);
}

abstract interface class ReminderCommandDriver {
  /// Must address only this app's reminder identity. A missing owned alarm
  /// is a successful cancellation. Never issue a global cancel.
  Future<void> cancelOwned(int notificationId);

  /// Replace the previous alarm with the same OS identity. Use generic copy
  /// only. Any thrown failure leaves the command outcome ambiguous until
  /// explicitly recovered; it must not release the reserved ID.
  Future<void> replaceOwned(ReminderRegistration registration);
}

enum ReminderCommandRunState { applied, stale, recoveryNeeded }

final class ReminderCommandRun {
  const ReminderCommandRun(this.state, this.acknowledged);

  final ReminderCommandRunState state;
  final int acknowledged;
}

/// Source-only coordinator. A generation check cannot be atomic with a
/// platform call. On drift during that call, preserve its durable observed
/// effect and stop; the next plan repairs it. The actual notification
/// callback must still fence current opt-in, permission and revision before
/// posting. This does not register any OS alarms by itself.
final class ReminderCommandRunner {
  const ReminderCommandRunner({
    required ReminderCommandJournal journal,
    required ReminderCommandDriver driver,
  }) : _journal = journal,
       _driver = driver;

  final ReminderCommandJournal _journal;
  final ReminderCommandDriver _driver;

  Future<ReminderCommandRun> apply(ReminderPlan plan) =>
      _journal.exclusively(() async {
        final fence = ReminderRevisionFence(
          generation: plan.snapshotGeneration,
          platformEpoch: plan.platformEpoch,
        );
        final commands = <ReminderCommand>[
          for (final id in plan.cancel)
            ReminderCommand._(
              fence: fence,
              notificationId: id,
              replacement: null,
            ),
          for (final registration in plan.replace)
            ReminderCommand._(
              fence: fence,
              notificationId: registration.notificationId,
              replacement: registration,
            ),
        ];
        var acknowledged = 0;
        if (!fence.matches(await _journal.readFence())) {
          return const ReminderCommandRun(ReminderCommandRunState.stale, 0);
        }
        for (final command in commands) {
          if (!fence.matches(await _journal.readFence())) {
            return ReminderCommandRun(
              ReminderCommandRunState.stale,
              acknowledged,
            );
          }
          final prepared = await _journal.prepare(command);
          switch (prepared) {
            case ReminderPreparation.stale:
              return ReminderCommandRun(
                ReminderCommandRunState.stale,
                acknowledged,
              );
            case ReminderPreparation.recoveryNeeded:
              return ReminderCommandRun(
                ReminderCommandRunState.recoveryNeeded,
                acknowledged,
              );
            case ReminderPreparation.alreadyApplied:
              continue;
            case ReminderPreparation.prepared:
              break;
          }
          if (!fence.matches(await _journal.readFence())) {
            await _journal.markNotDispatched(command);
            return ReminderCommandRun(
              ReminderCommandRunState.stale,
              acknowledged,
            );
          }

          try {
            final target = command.replacement;
            if (target == null) {
              await _driver.cancelOwned(command.notificationId);
            } else {
              await _driver.replaceOwned(target);
            }
            await _journal.recordApplied(command);
            acknowledged++;
          } catch (_) {
            // Do not log an OS message or guess whether the alarm changed.
            // The prepared intent and ID must survive for replay/recovery.
            return ReminderCommandRun(
              ReminderCommandRunState.recoveryNeeded,
              acknowledged,
            );
          }
        }
        return ReminderCommandRun(
          fence.matches(await _journal.readFence())
              ? ReminderCommandRunState.applied
              : ReminderCommandRunState.stale,
          acknowledged,
        );
      });
