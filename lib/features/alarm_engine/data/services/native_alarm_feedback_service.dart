import 'package:flutter/services.dart';
import 'package:tameni/core/utils/app_logger.dart';
import 'package:tameni/features/alarm_engine/domain/services/alarm_feedback_service.dart';

/// Multi-sensory haptic and audio feedback wrapped in resilient `try/catch` guards.
class NativeAlarmFeedbackService implements AlarmFeedbackService {
  const NativeAlarmFeedbackService();

  static const String _logTag = 'AlarmFeedback';

  @override
  Future<void> playGentleAlarm() async {
    try {
      await HapticFeedback.mediumImpact();
      await SystemSound.play(SystemSoundType.alert);
    } catch (error, stackTrace) {
      AppLogger.error(
        _logTag,
        'Failed to play gentle alarm feedback',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  @override
  Future<void> playUrgentAlarm() async {
    try {
      await HapticFeedback.heavyImpact();
      await HapticFeedback.vibrate();
      await SystemSound.play(SystemSoundType.alert);
    } catch (error, stackTrace) {
      AppLogger.error(
        _logTag,
        'Failed to play urgent alarm feedback',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  @override
  Future<void> stopAlarm() async {
    try {
      await HapticFeedback.selectionClick();
    } catch (error, stackTrace) {
      AppLogger.error(
        _logTag,
        'Failed to stop alarm feedback',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  @override
  Future<void> playConfirmationFeedback() async {
    try {
      await HapticFeedback.heavyImpact();
      await SystemSound.play(SystemSoundType.click);
    } catch (error, stackTrace) {
      AppLogger.error(
        _logTag,
        'Failed to play confirmation feedback',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }
}
