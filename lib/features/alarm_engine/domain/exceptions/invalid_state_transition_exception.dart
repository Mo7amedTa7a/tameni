import 'package:tameni/features/alarm_engine/domain/entities/escalation_stage.dart';

/// Thrown when an illegal transition is attempted in [CheckInStateMachine].
class InvalidStateTransitionException implements Exception {
  const InvalidStateTransitionException({
    required this.fromStage,
    required this.toStage,
    this.reason,
  });

  final EscalationStage fromStage;
  final EscalationStage toStage;
  final String? reason;

  @override
  String toString() {
    final suffix = reason == null ? '' : ' ($reason)';
    return 'InvalidStateTransitionException: '
        'Cannot transition from ${fromStage.code} to ${toStage.code}$suffix';
  }
}
