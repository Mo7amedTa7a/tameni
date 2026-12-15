import 'package:tameni/features/alarm_engine/domain/entities/escalation_stage.dart';
import 'package:tameni/features/caregiver_dashboard/domain/entities/check_in_history_entry.dart';

/// JSON adapter for [CheckInHistoryEntry].
class CheckInHistoryEntryModel {
  const CheckInHistoryEntryModel({
    required this.cycleId,
    required this.finalStage,
    required this.timestamp,
    required this.isSynced,
  });

  factory CheckInHistoryEntryModel.fromDomain(CheckInHistoryEntry entity) {
    return CheckInHistoryEntryModel(
      cycleId: entity.cycleId,
      finalStage: entity.finalStage,
      timestamp: entity.timestamp.toUtc(),
      isSynced: entity.isSynced,
    );
  }

  factory CheckInHistoryEntryModel.fromJson(Map<String, dynamic> json) {
    return CheckInHistoryEntryModel(
      cycleId: json['cycleId'] as String,
      finalStage: EscalationStage.fromCode(json['finalStage'] as String),
      timestamp: DateTime.parse(json['timestamp'] as String).toUtc(),
      isSynced: json['isSynced'] as bool? ?? false,
    );
  }

  final String cycleId;
  final EscalationStage finalStage;
  final DateTime timestamp;
  final bool isSynced;

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'cycleId': cycleId,
      'finalStage': finalStage.code,
      'timestamp': timestamp.toUtc().toIso8601String(),
      'isSynced': isSynced,
    };
  }

  CheckInHistoryEntry toDomain() {
    return CheckInHistoryEntry(
      cycleId: cycleId,
      finalStage: finalStage,
      timestamp: timestamp,
      isSynced: isSynced,
    );
  }
}
