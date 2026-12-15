import 'package:tameni/features/alarm_engine/domain/entities/check_in_cycle.dart';
import 'package:tameni/features/alarm_engine/domain/entities/escalation_policy.dart';
import 'package:tameni/features/alarm_engine/domain/entities/escalation_stage.dart';
import 'package:tameni/features/alarm_engine/domain/entities/stage_transition_record.dart';
import 'package:tameni/features/alarm_engine/domain/exceptions/invalid_state_transition_exception.dart';

/// Pure deterministic state machine governing daily check-in and escalation cycles.
///
/// Allowed transitions:
/// - `IDLE` -> `STAGE_1_GENTLE`
/// - `STAGE_1_GENTLE` -> `STAGE_2_REMINDER` | `ACKNOWLEDGED`
/// - `STAGE_2_REMINDER` -> `STAGE_3_URGENT` | `ACKNOWLEDGED`
/// - `STAGE_3_URGENT` -> `ESCALATED_EMERGENCY` | `ACKNOWLEDGED`
/// - `ESCALATED_EMERGENCY` -> `ACKNOWLEDGED`
/// - `ACKNOWLEDGED` -> idempotent on repeated acknowledge; reset only via [startNewDailyCycle]
class CheckInStateMachine {
  const CheckInStateMachine();

  /// Starts a fresh daily cycle in [EscalationStage.idle].
  CheckInCycle startNewDailyCycle({
    required String cycleId,
    required DateTime scheduledAt,
    required DateTime now,
  }) {
    return CheckInCycle.initial(
      cycleId: cycleId,
      scheduledAt: scheduledAt,
      createdAt: now,
    );
  }

  /// Transitions `IDLE` -> `STAGE_1_GENTLE` when the scheduled daily alarm fires.
  CheckInCycle triggerInitialAlarm(
    CheckInCycle current, {
    required DateTime now,
    EscalationPolicy policy = const EscalationPolicy(),
    String reason = 'scheduled_daily_alarm',
  }) {
    assert(policy.isValid, 'EscalationPolicy durations must be positive');
    if (current.currentStage != EscalationStage.idle) {
      throw InvalidStateTransitionException(
        fromStage: current.currentStage,
        toStage: EscalationStage.stage1Gentle,
        reason: 'Initial alarm can only trigger from IDLE',
      );
    }

    final utcNow = now.toUtc();
    return _transition(
      current: current,
      targetStage: EscalationStage.stage1Gentle,
      timestamp: utcNow,
      nextEscalationAt: utcNow.add(policy.stage1Duration),
      clearNextEscalationAt: false,
      reason: reason,
    );
  }

  /// Advances an unacknowledged cycle to its deterministic next escalation stage.
  CheckInCycle escalateToNextStage(
    CheckInCycle current, {
    required DateTime now,
    EscalationPolicy policy = const EscalationPolicy(),
    String reason = 'escalation_timeout_expired',
  }) {
    assert(policy.isValid, 'EscalationPolicy durations must be positive');
    final utcNow = now.toUtc();
    switch (current.currentStage) {
      case EscalationStage.idle:
        return triggerInitialAlarm(
          current,
          now: utcNow,
          policy: policy,
          reason: reason,
        );
      case EscalationStage.stage1Gentle:
        return _transition(
          current: current,
          targetStage: EscalationStage.stage2Reminder,
          timestamp: utcNow,
          nextEscalationAt: utcNow.add(policy.stage2Duration),
          clearNextEscalationAt: false,
          reason: reason,
        );
      case EscalationStage.stage2Reminder:
        return _transition(
          current: current,
          targetStage: EscalationStage.stage3Urgent,
          timestamp: utcNow,
          nextEscalationAt: utcNow.add(policy.stage3Duration),
          clearNextEscalationAt: false,
          reason: reason,
        );
      case EscalationStage.stage3Urgent:
        return _transition(
          current: current,
          targetStage: EscalationStage.escalatedEmergency,
          timestamp: utcNow,
          nextEscalationAt: null,
          clearNextEscalationAt: true,
          escalatedAt: utcNow,
          isPendingSync: true,
          reason: reason,
        );
      case EscalationStage.escalatedEmergency:
        throw const InvalidStateTransitionException(
          fromStage: EscalationStage.escalatedEmergency,
          toStage: EscalationStage.escalatedEmergency,
          reason: 'Cycle is already in ESCALATED_EMERGENCY',
        );
      case EscalationStage.acknowledged:
        throw const InvalidStateTransitionException(
          fromStage: EscalationStage.acknowledged,
          toStage: EscalationStage.stage2Reminder,
          reason: 'Cannot escalate an already acknowledged cycle',
        );
    }
  }

  /// Transitions any active unacknowledged stage to `ACKNOWLEDGED`, clearing timers.
  ///
  /// Idempotent if [current] is already `ACKNOWLEDGED`.
  CheckInCycle acknowledge(
    CheckInCycle current, {
    required DateTime now,
    String reason = 'elder_confirmed_safe',
  }) {
    if (current.currentStage == EscalationStage.acknowledged) {
      return current;
    }

    if (!current.currentStage.canBeAcknowledged) {
      throw InvalidStateTransitionException(
        fromStage: current.currentStage,
        toStage: EscalationStage.acknowledged,
        reason: 'Cannot acknowledge before daily alarm starts',
      );
    }

    final utcNow = now.toUtc();
    return _transition(
      current: current,
      targetStage: EscalationStage.acknowledged,
      timestamp: utcNow,
      nextEscalationAt: null,
      clearNextEscalationAt: true,
      acknowledgedAt: utcNow,
      isPendingSync: true,
      reason: reason,
    );
  }

  /// Allows the elder to proactively confirm safety from `IDLE` or any active stage.
  CheckInCycle acknowledgeProactively(
    CheckInCycle current, {
    required DateTime now,
    String reason = 'elder_proactive_check_in',
  }) {
    if (current.currentStage == EscalationStage.acknowledged) {
      return current;
    }

    final utcNow = now.toUtc();
    return _transition(
      current: current,
      targetStage: EscalationStage.acknowledged,
      timestamp: utcNow,
      nextEscalationAt: null,
      clearNextEscalationAt: true,
      acknowledgedAt: utcNow,
      isPendingSync: true,
      reason: reason,
    );
  }

  /// Deterministically catches up missed transitions after device reboot or OS Doze.
  CheckInCycle reconcileAfterWakeOrReboot(
    CheckInCycle current, {
    required DateTime now,
    EscalationPolicy policy = const EscalationPolicy(),
  }) {
    assert(policy.isValid, 'EscalationPolicy durations must be positive');
    final utcNow = now.toUtc();
    var working = current;

    if (working.currentStage == EscalationStage.acknowledged ||
        working.currentStage == EscalationStage.escalatedEmergency) {
      return working;
    }

    if (working.currentStage == EscalationStage.idle) {
      if (utcNow.isBefore(working.scheduledAt)) {
        return working;
      }
      working = triggerInitialAlarm(
        working,
        now: working.scheduledAt,
        policy: policy,
        reason: 'reconciled_scheduled_alarm',
      );
    }

    while (working.currentStage != EscalationStage.escalatedEmergency &&
        working.currentStage != EscalationStage.acknowledged) {
      final timeout = policy.timeoutForStage(working.currentStage);
      final deadline = working.nextEscalationAt ??
          (timeout == null ? null : working.stageEnteredAt.add(timeout));
      if (deadline == null || utcNow.isBefore(deadline)) {
        break;
      }
      working = escalateToNextStage(
        working,
        now: deadline,
        policy: policy,
        reason: 'reconciled_missed_escalation',
      );
    }

    return working;
  }

  /// Marks a cycle as successfully synchronized with the backend server.
  CheckInCycle markSynced(CheckInCycle current) {
    if (!current.isPendingSync) {
      return current;
    }
    return current.copyWith(isPendingSync: false);
  }

  CheckInCycle _transition({
    required CheckInCycle current,
    required EscalationStage targetStage,
    required DateTime timestamp,
    required DateTime? nextEscalationAt,
    required bool clearNextEscalationAt,
    required String reason,
    DateTime? acknowledgedAt,
    DateTime? escalatedAt,
    bool? isPendingSync,
  }) {
    final record = StageTransitionRecord(
      fromStage: current.currentStage,
      toStage: targetStage,
      timestamp: timestamp,
      reason: reason,
    );

    return current.copyWith(
      currentStage: targetStage,
      stageEnteredAt: timestamp,
      nextEscalationAt: nextEscalationAt,
      clearNextEscalationAt: clearNextEscalationAt,
      acknowledgedAt: acknowledgedAt,
      escalatedAt: escalatedAt,
      isPendingSync: isPendingSync,
      history: <StageTransitionRecord>[...current.history, record],
    );
  }
}
