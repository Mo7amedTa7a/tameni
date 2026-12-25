import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:tameni/core/utils/app_logger.dart';

/// Platform-safe MethodChannel bridge to Android Home Widgets & Lock-Screen SOS Service.
class NativeSafetyBridge {
  NativeSafetyBridge();

  static const MethodChannel _channel = MethodChannel('tameni/native_safety');
  static const String _logTag = 'NativeSafetyBridge';

  Future<bool> setSosLockNotificationEnabled(bool enabled) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return false;
    }
    try {
      final result = await _channel.invokeMethod<bool>(
        'setSosLockNotificationEnabled',
        <String, dynamic>{'enabled': enabled},
      );
      return result == true;
    } catch (error, stackTrace) {
      AppLogger.error(
        _logTag,
        'Failed toggling Android lock-screen SOS notification',
        error: error,
        stackTrace: stackTrace,
      );
      return false;
    }
  }

  Future<String?> consumeInitialWidgetAction() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return null;
    }
    try {
      return await _channel.invokeMethod<String>('consumeInitialAction');
    } catch (_) {
      return null;
    }
  }

  /// Registers a callback for warm-launch Android widget / lock-screen actions.
  void listenForActions(void Function(String action) onAction) {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return;
    }
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'onNativeAction' && call.arguments is String) {
        onAction(call.arguments as String);
      }
    });
  }

  void clearActionListener() {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return;
    }
    _channel.setMethodCallHandler(null);
  }
}
