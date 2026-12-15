import 'package:tameni/core/constants/alarm_constants.dart';
import 'package:tameni/features/alarm_engine/domain/entities/escalation_stage.dart';

/// Configurable time windows between escalation stages for a daily cycle.
class EscalationPolicy {
  const EscalationPolicy({
    this.stage1Duration = AlarmConstants.defaultStage1ToStage2Delay,
    this.stage2Duration = AlarmConstants.defaultStage2ToStage3Delay,
    this.stage3Duration = AlarmConstants.defaultStage3ToEmergencyDelay,
  });

  final Duration stage1Duration;
  final Duration stage2Duration;
  final Duration stage3Duration;

  /// Whether all stage escalation delays are strictly positive.
  bool get isValid =>
      stage1Duration > Duration.zero &&
      stage2Duration > Duration.zero &&
      stage3Duration > Duration.zero;

  /// Returns the duration before transitioning out of [stage], or `null` for terminal/idle stages.
  Duration? timeoutForStage(EscalationStage stage) {
    switch (stage) {
      case EscalationStage.stage1Gentle:
        return stage1Duration;
      case EscalationStage.stage2Reminder:
        return stage2Duration;
      case EscalationStage.stage3Urgent:
        return stage3Duration;
      case EscalationStage.idle:
      case EscalationStage.escalatedEmergency:
      case EscalationStage.acknowledged:
        return null;
    }
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is EscalationPolicy &&
        other.stage1Duration == stage1Duration &&
        other.stage2Duration == stage2Duration &&
        other.stage3Duration == stage3Duration;
  }

  @override
  int get hashCode =>
      Object.hash(stage1Duration, stage2Duration, stage3Duration);
}
