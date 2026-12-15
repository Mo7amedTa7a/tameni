import 'package:tameni/features/alarm_engine/domain/entities/escalation_stage.dart';

/// Persisted daily check-in outcome displayed to verified paired caregivers.
class CheckInHistoryEntry {
  const CheckInHistoryEntry({
    required this.cycleId,
    required this.finalStage,
    required this.timestamp,
    required this.isSynced,
  });

  final String cycleId;
  final EscalationStage finalStage;
  final DateTime timestamp;
  final bool isSynced;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is CheckInHistoryEntry &&
        other.cycleId == cycleId &&
        other.finalStage == finalStage &&
        other.timestamp == timestamp &&
        other.isSynced == isSynced;
  }

  @override
  int get hashCode => Object.hash(cycleId, finalStage, timestamp, isSynced);
}
