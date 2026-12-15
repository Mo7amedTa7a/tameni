import 'package:tameni/features/alarm_engine/domain/entities/escalation_stage.dart';
import 'package:tameni/features/alarm_engine/domain/entities/stage_transition_record.dart';

/// JSON serialization adapter for [StageTransitionRecord].
class StageTransitionRecordModel {
  const StageTransitionRecordModel({
    required this.fromStage,
    required this.toStage,
    required this.timestamp,
    required this.reason,
  });

  factory StageTransitionRecordModel.fromDomain(StageTransitionRecord entity) {
    return StageTransitionRecordModel(
      fromStage: entity.fromStage,
      toStage: entity.toStage,
      timestamp: entity.timestamp.toUtc(),
      reason: entity.reason,
    );
  }

  factory StageTransitionRecordModel.fromJson(Map<String, dynamic> json) {
    return StageTransitionRecordModel(
      fromStage: EscalationStage.fromCode(json['fromStage'] as String),
      toStage: EscalationStage.fromCode(json['toStage'] as String),
      timestamp: DateTime.parse(json['timestamp'] as String).toUtc(),
      reason: json['reason'] as String,
    );
  }

  final EscalationStage fromStage;
  final EscalationStage toStage;
  final DateTime timestamp;
  final String reason;

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'fromStage': fromStage.code,
      'toStage': toStage.code,
      'timestamp': timestamp.toUtc().toIso8601String(),
      'reason': reason,
    };
  }

  StageTransitionRecord toDomain() {
    return StageTransitionRecord(
      fromStage: fromStage,
      toStage: toStage,
      timestamp: timestamp,
      reason: reason,
    );
  }
}
