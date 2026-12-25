/// Default timing, identifiers, and threshold constants for the alarm and safety engine.
abstract final class AlarmConstants {
  /// Default daily check-in hour (24h local time).
  static const int defaultDailyAlarmHour = 9;

  /// Default daily check-in minute.
  static const int defaultDailyAlarmMinute = 0;

  /// Default delay between Stage 1 (Gentle) and Stage 2 (Reminder).
  static const Duration defaultStage1ToStage2Delay = Duration(minutes: 30);

  /// Default delay between Stage 2 (Reminder) and Stage 3 (Urgent).
  static const Duration defaultStage2ToStage3Delay = Duration(minutes: 15);

  /// Default delay between Stage 3 (Urgent) and Emergency Escalation.
  static const Duration defaultStage3ToEmergencyDelay = Duration(minutes: 15);

  /// Battery percentage below which caregivers receive a low-battery warning.
  static const int lowBatteryThresholdPercent = 15;

  /// Safety buffer added after all escalation stages before the next daily slot.
  static const int minSlotBufferMinutes = 15;

  /// Maximum number of daily check-in slots allowed per elder (matches backend limit).
  static const int maxDailyAlarmSlots = 12;

  /// Deterministic native alarm ID helper per daily slot index.
  static int stageAlarmIdForSlot(int slotIndex, int baseStageId) =>
      baseStageId + (slotIndex * 10);

  /// Validity window for short-lived OTP/QR caregiver pairing codes.
  static const Duration pairingCodeExpiry = Duration(minutes: 10);

  /// Number of digits in the cryptographic single-use pairing OTP.
  static const int pairingOtpLength = 6;

  /// Minimum cooldown between emergency alert triggers to prevent alert storms.
  static const Duration emergencyAlertCooldown = Duration(minutes: 5);

  /// Deterministic native alarm / notification IDs for each stage.
  static const int stage1AlarmId = 1001;
  static const int stage2AlarmId = 1002;
  static const int stage3AlarmId = 1003;
  static const int emergencyAlarmId = 1004;

  /// Android notification channel identifiers (v2 with USAGE_ALARM audio attributes).
  static const String gentleAlarmChannelId = 'tameni_gentle_alarm_v2';
  static const String urgentAlarmChannelId = 'tameni_urgent_alarm_v2';
}
