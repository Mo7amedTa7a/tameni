import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:tameni/core/constants/alarm_constants.dart';
import 'package:tameni/core/constants/api_constants.dart';
import 'package:tameni/core/utils/app_logger.dart';
import 'package:tameni/features/caregiver_dashboard/domain/services/push_notification_service.dart';

/// Top-level background handler for incoming FCM alerts when app is terminated/backgrounded.
@pragma('vm:entry-point')
Future<void> tameniFirebaseBackgroundHandler(RemoteMessage message) async {
  const logTag = 'TameniFcmBg';
  try {
    await FcmPushNotificationService.ensureInitializedStatic();
    await FcmPushNotificationService.presentRemoteAlert(message);
  } catch (error, stackTrace) {
    AppLogger.error(
      logTag,
      'Failed to process background FCM message',
      error: error,
      stackTrace: stackTrace,
    );
  }
}

/// Resilient Firebase Cloud Messaging wrapper that degrades gracefully if unconfigured.
class FcmPushNotificationService implements PushNotificationService {
  FcmPushNotificationService();

  static const String _logTag = 'FcmPushService';
  static bool _initialized = false;
  static bool _listenersAttached = false;

  @override
  bool get isInitialized => _initialized;

  static Future<bool> ensureInitializedStatic() async {
    if (_initialized) return true;

    try {
      if (kIsWeb && !ApiConstants.hasDartDefineFirebaseOptions) {
        return false;
      }

      if (Firebase.apps.isEmpty) {
        if (ApiConstants.hasDartDefineFirebaseOptions) {
          await Firebase.initializeApp(
            options: const FirebaseOptions(
              apiKey: ApiConstants.firebaseApiKey,
              appId: ApiConstants.firebaseAppId,
              messagingSenderId: ApiConstants.firebaseMessagingSenderId,
              projectId: ApiConstants.firebaseProjectId,
            ),
          );
        } else {
          await Firebase.initializeApp();
        }
      }

      _initialized = true;
      return true;
    } catch (error) {
      AppLogger.warning(
        _logTag,
        'Firebase not yet configured on this target: $error',
      );
      return false;
    }
  }

  @override
  Future<bool> initialize() async {
    final ready = await ensureInitializedStatic();
    if (!ready) return false;

    if (!_listenersAttached) {
      try {
        if (!kIsWeb) {
          FirebaseMessaging.onBackgroundMessage(tameniFirebaseBackgroundHandler);
        }
        FirebaseMessaging.onMessage.listen((message) {
          unawaited(presentRemoteAlert(message));
        });
        _listenersAttached = true;
      } catch (error, stackTrace) {
        AppLogger.error(
          _logTag,
          'Failed to attach FCM listeners',
          error: error,
          stackTrace: stackTrace,
        );
      }
    }
    return true;
  }

  @override
  Future<String?> getDeviceToken() async {
    final ready = await initialize();
    if (!ready) return null;

    try {
      final messaging = FirebaseMessaging.instance;
      await messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
        criticalAlert: true,
      );

      final tokenFuture = messaging.onRegistered.first.timeout(
        const Duration(seconds: 10),
      );
      if (kIsWeb && ApiConstants.firebaseWebVapidKey.isNotEmpty) {
        await messaging.register(
          vapidKey: ApiConstants.firebaseWebVapidKey,
        );
      } else {
        await messaging.register();
      }
      return await tokenFuture;
    } catch (error, stackTrace) {
      AppLogger.error(
        _logTag,
        'Failed to obtain FCM device token',
        error: error,
        stackTrace: stackTrace,
      );
      return null;
    }
  }

  static Future<void> presentRemoteAlert(RemoteMessage message) async {
    try {
      final title = message.notification?.title ?? message.data['title'];
      final body = message.notification?.body ?? message.data['body'];
      if (title == null && body == null) return;

      final plugin = FlutterLocalNotificationsPlugin();
      const initSettings = InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(),
      );
      await plugin.initialize(settings: initSettings);

      await plugin.show(
        id: DateTime.now().millisecondsSinceEpoch.remainder(100000),
        title: title,
        body: body,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            AlarmConstants.urgentAlarmChannelId,
            'Tameni Emergency Alerts',
            importance: Importance.max,
            priority: Priority.max,
            fullScreenIntent: true,
          ),
          iOS: DarwinNotificationDetails(
            presentAlert: true,
            presentSound: true,
            interruptionLevel: InterruptionLevel.timeSensitive,
          ),
        ),
      );
    } catch (error, stackTrace) {
      AppLogger.error(
        _logTag,
        'Failed to present local notification from FCM payload',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }
}
