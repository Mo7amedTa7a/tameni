import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:tameni/core/utils/app_logger.dart';
import 'package:tameni/features/alarm_engine/data/services/web_alarm_audio.dart';
import 'package:tameni/features/alarm_engine/domain/services/alarm_feedback_service.dart';

/// Multi-sensory native Android USAGE_ALARM ringtone + Browser Web Audio API alarm feedback.
class NativeAlarmFeedbackService implements AlarmFeedbackService {
  const NativeAlarmFeedbackService();

  static const String _logTag = 'AlarmFeedback';
  static const MethodChannel _channel = MethodChannel('tameni/native_safety');

  bool get _isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  @override
  Future<void> playGentleAlarm() async {
    try {
      await HapticFeedback.mediumImpact();
      if (_isAndroid) {
        await _channel.invokeMethod<bool>(
          'playGentleAlarm',
          const <String, dynamic>{'maxDurationMs': 0},
        );
      } else if (kIsWeb) {
        webPlayAlarm(urgent: false, maxDurationMs: 0);
      } else {
        await SystemSound.play(SystemSoundType.alert);
      }
    } catch (error, stackTrace) {
      AppLogger.error(
        _logTag,
        'Failed to play gentle alarm feedback',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  /// Plays a finite 4-second audible alarm preview (e.g., for onboarding / volume test).
  Future<void> playAlarmTestPreview() async {
    try {
      await HapticFeedback.mediumImpact();
      if (_isAndroid) {
        await _channel.invokeMethod<bool>(
          'playGentleAlarm',
          const <String, dynamic>{'maxDurationMs': 4000},
        );
      } else if (kIsWeb) {
        webPlayAlarm(urgent: false, maxDurationMs: 4000);
      } else {
        await SystemSound.play(SystemSoundType.alert);
      }
    } catch (error, stackTrace) {
      AppLogger.error(
        _logTag,
        'Failed to play alarm test preview',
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
      if (_isAndroid) {
        await _channel.invokeMethod<bool>(
          'playUrgentAlarm',
          const <String, dynamic>{'maxDurationMs': 0},
        );
      } else if (kIsWeb) {
        webPlayAlarm(urgent: true, maxDurationMs: 0);
      } else {
        await SystemSound.play(SystemSoundType.alert);
      }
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
      if (_isAndroid) {
        await _channel.invokeMethod<bool>('stopAlarm');
      } else if (kIsWeb) {
        webStopAlarm();
      }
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
      if (_isAndroid) {
        await _channel.invokeMethod<bool>('playConfirmationChime');
      } else if (kIsWeb) {
        webPlayConfirmation();
      } else {
        await SystemSound.play(SystemSoundType.click);
      }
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
