import 'package:tameni/features/alarm_engine/domain/entities/check_in_cycle.dart';
import 'package:tameni/features/alarm_engine/domain/entities/escalation_policy.dart';

/// Contract for persisting and advancing the daily check-in state machine offline.
abstract interface class CheckInStateRepository {
  /// Loads the currently persisted cycle from encrypted storage, or `null` if none exists.
  Future<CheckInCycle?> loadCurrentCycle();

  /// Persists [cycle] atomically to encrypted local storage.
  Future<void> saveCycle(CheckInCycle cycle);

  /// Restores an existing cycle (reconciling missed stages) or creates a new `IDLE` cycle.
  Future<CheckInCycle> initializeOrRestoreCycle({
    required String cycleId,
    required DateTime scheduledAt,
    required DateTime now,
    EscalationPolicy policy = const EscalationPolicy(),
  });

  /// Transitions the active cycle from `IDLE` to `STAGE_1_GENTLE` and persists it.
  Future<CheckInCycle> triggerStage1({
    required DateTime now,
    EscalationPolicy policy = const EscalationPolicy(),
  });

  /// Advances the active cycle to the next escalation stage and persists it.
  Future<CheckInCycle> escalate({
    required DateTime now,
    EscalationPolicy policy = const EscalationPolicy(),
  });

  /// Marks the active cycle `ACKNOWLEDGED`, clears escalation timers, and queues sync.
  Future<CheckInCycle> acknowledgeCheckIn({required DateTime now});

  /// Allows proactive confirmation from `IDLE` or active stages and queues sync.
  Future<CheckInCycle> acknowledgeProactively({required DateTime now});

  /// Reconciles the persisted cycle after device reboot or background wakeup.
  Future<CheckInCycle?> reconcileCycle({
    required DateTime now,
    EscalationPolicy policy = const EscalationPolicy(),
  });

  /// Returns all cycles queued locally while offline awaiting backend synchronization.
  Future<List<CheckInCycle>> loadPendingSyncQueue();

  /// Removes [cycleId] from the offline sync queue and updates the active cycle if matching.
  Future<void> markCycleSynced(String cycleId);
}
