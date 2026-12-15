import 'package:flutter_test/flutter_test.dart';
import 'package:tameni/features/alarm_engine/domain/entities/check_in_cycle.dart';
import 'package:tameni/features/alarm_engine/domain/entities/escalation_policy.dart';
import 'package:tameni/features/alarm_engine/domain/entities/escalation_stage.dart';
import 'package:tameni/features/alarm_engine/domain/exceptions/invalid_state_transition_exception.dart';
import 'package:tameni/features/alarm_engine/domain/services/check_in_state_machine.dart';

void main() {
  const machine = CheckInStateMachine();
  const policy = EscalationPolicy(
    stage1Duration: Duration(minutes: 30),
    stage2Duration: Duration(minutes: 15),
    stage3Duration: Duration(minutes: 15),
  );

  group('EscalationStage', () {
    test('exposes exact canonical string codes and round-trips via fromCode', () {
      const expected = <EscalationStage, String>{
        EscalationStage.idle: 'IDLE',
        EscalationStage.stage1Gentle: 'STAGE_1_GENTLE',
        EscalationStage.stage2Reminder: 'STAGE_2_REMINDER',
        EscalationStage.stage3Urgent: 'STAGE_3_URGENT',
        EscalationStage.escalatedEmergency: 'ESCALATED_EMERGENCY',
        EscalationStage.acknowledged: 'ACKNOWLEDGED',
      };

      expect(EscalationStage.values.length, expected.length);
      for (final entry in expected.entries) {
        expect(entry.key.code, entry.value);
        expect(EscalationStage.fromCode(entry.value), entry.key);
      }

      expect(
        () => EscalationStage.fromCode('UNKNOWN_STAGE'),
        throwsArgumentError,
      );
    });

    test('restricts active escalation location eligibility strictly', () {
      expect(EscalationStage.idle.isActiveEscalation, isFalse);
      expect(EscalationStage.stage1Gentle.isActiveEscalation, isFalse);
      expect(EscalationStage.stage2Reminder.isActiveEscalation, isTrue);
      expect(EscalationStage.stage3Urgent.isActiveEscalation, isTrue);
      expect(EscalationStage.escalatedEmergency.isActiveEscalation, isTrue);
      expect(EscalationStage.acknowledged.isActiveEscalation, isFalse);
    });
  });

  group('CheckInStateMachine', () {
    final scheduledAt = DateTime.utc(2026, 12, 15, 9, 0);
    final createdAt = DateTime.utc(2026, 12, 15, 0, 5);

    test('progresses deterministically through all escalation stages', () {
      final initial = machine.startNewDailyCycle(
        cycleId: 'cycle-2026-12-15',
        scheduledAt: scheduledAt,
        now: createdAt,
      );
      expect(initial.currentStage, EscalationStage.idle);
      expect(initial.nextEscalationAt, scheduledAt);

      final stage1 = machine.triggerInitialAlarm(
        initial,
        now: scheduledAt,
        policy: policy,
      );
      expect(stage1.currentStage, EscalationStage.stage1Gentle);
      expect(stage1.nextEscalationAt, DateTime.utc(2026, 12, 15, 9, 30));
      expect(stage1.history.length, 1);

      final stage2 = machine.escalateToNextStage(
        stage1,
        now: DateTime.utc(2026, 12, 15, 9, 30),
        policy: policy,
      );
      expect(stage2.currentStage, EscalationStage.stage2Reminder);
      expect(stage2.nextEscalationAt, DateTime.utc(2026, 12, 15, 9, 45));

      final stage3 = machine.escalateToNextStage(
        stage2,
        now: DateTime.utc(2026, 12, 15, 9, 45),
        policy: policy,
      );
      expect(stage3.currentStage, EscalationStage.stage3Urgent);
      expect(stage3.nextEscalationAt, DateTime.utc(2026, 12, 15, 10, 0));

      final emergency = machine.escalateToNextStage(
        stage3,
        now: DateTime.utc(2026, 12, 15, 10, 0),
        policy: policy,
      );
      expect(emergency.currentStage, EscalationStage.escalatedEmergency);
      expect(emergency.nextEscalationAt, isNull);
      expect(emergency.escalatedAt, DateTime.utc(2026, 12, 15, 10, 0));
      expect(emergency.isPendingSync, isTrue);
      expect(emergency.history.length, 4);
    });

    test('acknowledge clears timers, sets sync flag, and is idempotent', () {
      final initial = machine.startNewDailyCycle(
        cycleId: 'cycle-ack',
        scheduledAt: scheduledAt,
        now: createdAt,
      );

      for (final stagesToAdvance in <int>[1, 2, 3, 4]) {
        CheckInCycle cycle = initial;
        var cursor = scheduledAt;
        for (var i = 0; i < stagesToAdvance; i++) {
          cycle = machine.escalateToNextStage(
            cycle,
            now: cursor,
            policy: policy,
          );
          cursor = cycle.nextEscalationAt ?? cursor;
        }

        final ackTime = DateTime.utc(2026, 12, 15, 10, 5);
        final acknowledged = machine.acknowledge(cycle, now: ackTime);
        expect(acknowledged.currentStage, EscalationStage.acknowledged);
        expect(acknowledged.nextEscalationAt, isNull);
        expect(acknowledged.acknowledgedAt, ackTime);
        expect(acknowledged.isPendingSync, isTrue);

        // Idempotent when called again.
        final repeated = machine.acknowledge(
          acknowledged,
          now: ackTime.add(const Duration(minutes: 2)),
        );
        expect(repeated, acknowledged);
      }
    });

    test('throws InvalidStateTransitionException for illegal transitions', () {
      final idle = machine.startNewDailyCycle(
        cycleId: 'cycle-illegal',
        scheduledAt: scheduledAt,
        now: createdAt,
      );

      expect(
        () => machine.acknowledge(idle, now: createdAt),
        throwsA(isA<InvalidStateTransitionException>()),
      );

      final stage1 = machine.triggerInitialAlarm(idle, now: scheduledAt);
      expect(
        () => machine.triggerInitialAlarm(stage1, now: scheduledAt),
        throwsA(isA<InvalidStateTransitionException>()),
      );

      final acknowledged = machine.acknowledge(
        stage1,
        now: scheduledAt.add(const Duration(minutes: 1)),
      );
      expect(
        () => machine.escalateToNextStage(
          acknowledged,
          now: scheduledAt.add(const Duration(minutes: 40)),
        ),
        throwsA(isA<InvalidStateTransitionException>()),
      );
    });

    test('reconcileAfterWakeOrReboot deterministically catches up missed stages', () {
      final idle = machine.startNewDailyCycle(
        cycleId: 'cycle-reboot',
        scheduledAt: scheduledAt,
        now: createdAt,
      );

      // Before scheduledAt -> stays IDLE.
      final beforeAlarm = machine.reconcileAfterWakeOrReboot(
        idle,
        now: DateTime.utc(2026, 12, 15, 8, 59),
        policy: policy,
      );
      expect(beforeAlarm.currentStage, EscalationStage.idle);

      // Device wakes up 50 minutes after scheduledAt (past 30m + 15m -> Stage 3).
      final wokeAtStage3 = machine.reconcileAfterWakeOrReboot(
        idle,
        now: DateTime.utc(2026, 12, 15, 9, 50),
        policy: policy,
      );
      expect(wokeAtStage3.currentStage, EscalationStage.stage3Urgent);
      expect(wokeAtStage3.nextEscalationAt, DateTime.utc(2026, 12, 15, 10, 0));

      // Device wakes up 70 minutes after scheduledAt -> Escalated Emergency.
      final wokeAtEmergency = machine.reconcileAfterWakeOrReboot(
        wokeAtStage3,
        now: DateTime.utc(2026, 12, 15, 10, 10),
        policy: policy,
      );
      expect(wokeAtEmergency.currentStage, EscalationStage.escalatedEmergency);
      expect(wokeAtEmergency.nextEscalationAt, isNull);
      expect(wokeAtEmergency.isPendingSync, isTrue);
    });

    test('acknowledgeProactively allows early confirmation from IDLE', () {
      final idle = machine.startNewDailyCycle(
        cycleId: 'cycle-proactive',
        scheduledAt: scheduledAt,
        now: createdAt,
      );

      final earlyAckTime = DateTime.utc(2026, 12, 15, 7, 30);
      final acked = machine.acknowledgeProactively(idle, now: earlyAckTime);
      expect(acked.currentStage, EscalationStage.acknowledged);
      expect(acked.acknowledgedAt, earlyAckTime);
      expect(acked.nextEscalationAt, isNull);
      expect(acked.isPendingSync, isTrue);
    });
  });
}
