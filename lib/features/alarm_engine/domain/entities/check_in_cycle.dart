import 'package:tameni/features/alarm_engine/domain/entities/escalation_stage.dart';
import 'package:tameni/features/alarm_engine/domain/entities/stage_transition_record.dart';

/// Immutable persisted snapshot of a single daily check-in and escalation cycle.
class CheckInCycle {
  CheckInCycle({
    required this.cycleId,
    required this.currentStage,
    required this.scheduledAt,
    required this.stageEnteredAt,
    this.nextEscalationAt,
    this.acknowledgedAt,
    this.escalatedAt,
    this.isPendingSync = false,
    List<StageTransitionRecord> history = const <StageTransitionRecord>[],
  }) : history = List<StageTransitionRecord>.unmodifiable(history);

  /// Creates a fresh daily cycle starting deterministically in [EscalationStage.idle].
  factory CheckInCycle.initial({
    required String cycleId,
    required DateTime scheduledAt,
    required DateTime createdAt,
  }) {
    return CheckInCycle(
      cycleId: cycleId,
      currentStage: EscalationStage.idle,
      scheduledAt: scheduledAt.toUtc(),
      stageEnteredAt: createdAt.toUtc(),
      nextEscalationAt: scheduledAt.toUtc(),
      isPendingSync: false,
      history: const <StageTransitionRecord>[],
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
  final List<StageTransitionRecord> history;

  CheckInCycle copyWith({
    String? cycleId,
    EscalationStage? currentStage,
    DateTime? scheduledAt,
    DateTime? stageEnteredAt,
    DateTime? nextEscalationAt,
    bool clearNextEscalationAt = false,
    DateTime? acknowledgedAt,
    bool clearAcknowledgedAt = false,
    DateTime? escalatedAt,
    bool clearEscalatedAt = false,
    bool? isPendingSync,
    List<StageTransitionRecord>? history,
  }) {
    return CheckInCycle(
      cycleId: cycleId ?? this.cycleId,
      currentStage: currentStage ?? this.currentStage,
      scheduledAt: scheduledAt ?? this.scheduledAt,
      stageEnteredAt: stageEnteredAt ?? this.stageEnteredAt,
      nextEscalationAt: clearNextEscalationAt
          ? null
          : (nextEscalationAt ?? this.nextEscalationAt),
      acknowledgedAt: clearAcknowledgedAt
          ? null
          : (acknowledgedAt ?? this.acknowledgedAt),
      escalatedAt:
          clearEscalatedAt ? null : (escalatedAt ?? this.escalatedAt),
      isPendingSync: isPendingSync ?? this.isPendingSync,
      history: history ?? this.history,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is CheckInCycle &&
        other.cycleId == cycleId &&
        other.currentStage == currentStage &&
        other.scheduledAt == scheduledAt &&
        other.stageEnteredAt == stageEnteredAt &&
        other.nextEscalationAt == nextEscalationAt &&
        other.acknowledgedAt == acknowledgedAt &&
        other.escalatedAt == escalatedAt &&
        other.isPendingSync == isPendingSync &&
        _listsEqual(other.history, history);
  }

  @override
  int get hashCode => Object.hash(
        cycleId,
        currentStage,
        scheduledAt,
        stageEnteredAt,
        nextEscalationAt,
        acknowledgedAt,
        escalatedAt,
        isPendingSync,
        Object.hashAll(history),
      );

  static bool _listsEqual<T>(List<T> a, List<T> b) {
    if (identical(a, b)) return true;
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
