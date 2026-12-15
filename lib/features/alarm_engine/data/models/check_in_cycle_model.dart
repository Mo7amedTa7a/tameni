import 'package:tameni/features/alarm_engine/data/models/stage_transition_record_model.dart';
import 'package:tameni/features/alarm_engine/domain/entities/check_in_cycle.dart';
import 'package:tameni/features/alarm_engine/domain/entities/escalation_stage.dart';

/// JSON serialization adapter for [CheckInCycle].
class CheckInCycleModel {
  const CheckInCycleModel({
    required this.cycleId,
    required this.currentStage,
    required this.scheduledAt,
    required this.stageEnteredAt,
    this.nextEscalationAt,
    this.acknowledgedAt,
    this.escalatedAt,
    this.isPendingSync = false,
    this.history = const <StageTransitionRecordModel>[],
  });

  factory CheckInCycleModel.fromDomain(CheckInCycle entity) {
    return CheckInCycleModel(
      cycleId: entity.cycleId,
      currentStage: entity.currentStage,
      scheduledAt: entity.scheduledAt.toUtc(),
      stageEnteredAt: entity.stageEnteredAt.toUtc(),
      nextEscalationAt: entity.nextEscalationAt?.toUtc(),
      acknowledgedAt: entity.acknowledgedAt?.toUtc(),
      escalatedAt: entity.escalatedAt?.toUtc(),
      isPendingSync: entity.isPendingSync,
      history: entity.history
          .map(StageTransitionRecordModel.fromDomain)
          .toList(growable: false),
    );
  }

  factory CheckInCycleModel.fromJson(Map<String, dynamic> json) {
    final rawHistory = json['history'] as List<dynamic>? ?? const <dynamic>[];
    return CheckInCycleModel(
      cycleId: json['cycleId'] as String,
      currentStage: EscalationStage.fromCode(json['currentStage'] as String),
      scheduledAt: DateTime.parse(json['scheduledAt'] as String).toUtc(),
      stageEnteredAt: DateTime.parse(json['stageEnteredAt'] as String).toUtc(),
      nextEscalationAt: _parseOptionalDate(json['nextEscalationAt']),
      acknowledgedAt: _parseOptionalDate(json['acknowledgedAt']),
      escalatedAt: _parseOptionalDate(json['escalatedAt']),
      isPendingSync: json['isPendingSync'] as bool? ?? false,
      history: rawHistory
          .map(
            (item) => StageTransitionRecordModel.fromJson(
              Map<String, dynamic>.from(item as Map),
            ),
          )
          .toList(growable: false),
    );
  }

  final String cycleId;
  final EscalationStage currentStage;
  final DateTime scheduledAt;
  final DateTime stageEnteredAt;
  final DateTime? nextEscalationAt;
  final DateTime? acknowledgedAt;
  final DateTime? escalatedAt;
  final bool isPendingSync;
  final List<StageTransitionRecordModel> history;

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'cycleId': cycleId,
      'currentStage': currentStage.code,
      'scheduledAt': scheduledAt.toUtc().toIso8601String(),
      'stageEnteredAt': stageEnteredAt.toUtc().toIso8601String(),
      'nextEscalationAt': nextEscalationAt?.toUtc().toIso8601String(),
      'acknowledgedAt': acknowledgedAt?.toUtc().toIso8601String(),
      'escalatedAt': escalatedAt?.toUtc().toIso8601String(),
      'isPendingSync': isPendingSync,
      'history': history.map((item) => item.toJson()).toList(growable: false),
    };
  }

  CheckInCycle toDomain() {
    return CheckInCycle(
      cycleId: cycleId,
      currentStage: currentStage,
      scheduledAt: scheduledAt,
      stageEnteredAt: stageEnteredAt,
      nextEscalationAt: nextEscalationAt,
      acknowledgedAt: acknowledgedAt,
      escalatedAt: escalatedAt,
      isPendingSync: isPendingSync,
      history: history.map((item) => item.toDomain()).toList(growable: false),
    );
  }

  static DateTime? _parseOptionalDate(dynamic value) {
    if (value == null) return null;
    return DateTime.parse(value as String).toUtc();
  }
}
