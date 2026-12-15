/// Deterministic states for the daily elder check-in and escalation cycle.
enum EscalationStage {
  idle('IDLE'),
  stage1Gentle('STAGE_1_GENTLE'),
  stage2Reminder('STAGE_2_REMINDER'),
  stage3Urgent('STAGE_3_URGENT'),
  escalatedEmergency('ESCALATED_EMERGENCY'),
  acknowledged('ACKNOWLEDGED');

  const EscalationStage(this.code);

  /// Canonical persisted and API wire identifier.
  final String code;

  /// Resolves an [EscalationStage] from its canonical [code].
  ///
  /// Throws [ArgumentError] if [code] does not match a known stage.
  static EscalationStage fromCode(String code) {
    for (final stage in values) {
      if (stage.code == code) {
        return stage;
      }
    }
    throw ArgumentError.value(code, 'code', 'Unknown EscalationStage code');
  }

  /// Whether the cycle currently requires a check-in response from the elder.
  bool get canBeAcknowledged =>
      this != EscalationStage.idle && this != EscalationStage.acknowledged;

  /// Whether this stage has progressed past the initial gentle alarm without response.
  ///
  /// Per `security-privacy`, conditional location sharing (when enabled) is
  /// strictly restricted to active unacknowledged escalation states.
  bool get isActiveEscalation =>
      this == EscalationStage.stage2Reminder ||
      this == EscalationStage.stage3Urgent ||
      this == EscalationStage.escalatedEmergency;

  /// Whether the device should show a full-screen wake check-in screen.
  bool get requiresFullScreenWake =>
      this == EscalationStage.stage1Gentle ||
      this == EscalationStage.stage2Reminder ||
      this == EscalationStage.stage3Urgent;

  /// Whether the alarm should play at loud volume with continuous vibration.
  bool get requiresLoudUrgentAlarm => this == EscalationStage.stage3Urgent;

  /// Whether paired caregivers and emergency contacts should be notified.
  bool get triggersCaregiverAlert =>
      this == EscalationStage.escalatedEmergency;
}
