import 'package:tameni/features/alarm_engine/domain/entities/escalation_stage.dart';

/// Immutable audit record capturing a single state machine transition.
class StageTransitionRecord {
  const StageTransitionRecord({
    required this.fromStage,
    required this.toStage,
    required this.timestamp,
    required this.reason,
  });

  final EscalationStage fromStage;
  final EscalationStage toStage;
  final DateTime timestamp;
  final String reason;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is StageTransitionRecord &&
        other.fromStage == fromStage &&
        other.toStage == toStage &&
        other.timestamp == timestamp &&
        other.reason == reason;
  }

  @override
  int get hashCode => Object.hash(fromStage, toStage, timestamp, reason);
}
