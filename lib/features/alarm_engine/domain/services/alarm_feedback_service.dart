/// Multi-sensory haptic and audio feedback contract for elder check-in interactions.
abstract interface class AlarmFeedbackService {
  Future<void> playGentleAlarm();
  Future<void> playUrgentAlarm();
  Future<void> stopAlarm();
  Future<void> playConfirmationFeedback();
}
