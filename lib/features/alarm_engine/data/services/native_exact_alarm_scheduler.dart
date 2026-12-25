import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:tameni/core/constants/alarm_constants.dart';
import 'package:tameni/core/utils/app_logger.dart';
import 'package:tameni/features/alarm_engine/data/services/android_alarm_bridge.dart';
import 'package:tameni/features/alarm_engine/domain/entities/alarm_permission_status.dart';
import 'package:tameni/features/alarm_engine/domain/entities/alarm_schedule_config.dart';
import 'package:tameni/features/alarm_engine/domain/entities/check_in_cycle.dart';
import 'package:tameni/features/alarm_engine/domain/entities/escalation_policy.dart';
import 'package:tameni/features/alarm_engine/domain/entities/escalation_stage.dart';
import 'package:tameni/features/alarm_engine/domain/services/exact_alarm_scheduler.dart';
import 'package:tameni/l10n/app_localizations.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

/// Native exact alarm & full-screen wake notification scheduler resilient to OS Doze.
class NativeExactAlarmScheduler implements ExactAlarmScheduler {
  NativeExactAlarmScheduler({
    FlutterLocalNotificationsPlugin? notificationsPlugin,
    Locale fallbackLocale = const Locale('ar'),
  })  : _notifications =
            notificationsPlugin ?? FlutterLocalNotificationsPlugin(),
        _fallbackLocale = fallbackLocale;

  static const String _logTag = 'ExactAlarmScheduler';
  static bool _timezonesInitialized = false;

  final FlutterLocalNotificationsPlugin _notifications;
  final Locale _fallbackLocale;
  bool _initialized = false;

  bool get _isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  @override
  Future<void> initialize() async {
    if (_initialized) return;

    try {
      if (!_timezonesInitialized) {
        tz_data.initializeTimeZones();
        _timezonesInitialized = true;
      }

      const androidSettings = AndroidInitializationSettings(
        '@mipmap/ic_launcher',
      );
      const darwinSettings = DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      );
      const initSettings = InitializationSettings(
        android: androidSettings,
        iOS: darwinSettings,
      );

      await _notifications.initialize(settings: initSettings);
      if (_isAndroid) {
        await _createAlarmNotificationChannels();
        await initializeAndroidAlarmManager();
      }
      _initialized = true;
    } catch (error, stackTrace) {
      AppLogger.error(
        _logTag,
        'Failed to initialize native exact alarm scheduler',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  @override
  Future<void> scheduleCycleAlarms({
    required CheckInCycle cycle,
    required EscalationPolicy policy,
  }) async {
    await initialize();
    await cancelCycleAlarms();

    if (cycle.currentStage == EscalationStage.acknowledged ||
        cycle.currentStage == EscalationStage.escalatedEmergency) {
      return;
    }

    final l10n = lookupAppLocalizations(_fallbackLocale);
    final nowUtc = DateTime.now().toUtc();

    final stage1At = cycle.currentStage == EscalationStage.idle
        ? cycle.scheduledAt.toUtc()
        : cycle.stageEnteredAt.toUtc();
    final stage2At = cycle.currentStage == EscalationStage.stage1Gentle
        ? (cycle.nextEscalationAt ?? stage1At.add(policy.stage1Duration))
        : (cycle.currentStage == EscalationStage.idle
            ? stage1At.add(policy.stage1Duration)
            : cycle.stageEnteredAt.toUtc());
    final stage3At = cycle.currentStage == EscalationStage.stage2Reminder
        ? (cycle.nextEscalationAt ?? stage2At.add(policy.stage2Duration))
        : stage2At.add(policy.stage2Duration);
    final emergencyAt = cycle.currentStage == EscalationStage.stage3Urgent
        ? (cycle.nextEscalationAt ?? stage3At.add(policy.stage3Duration))
        : stage3At.add(policy.stage3Duration);

    if (cycle.currentStage == EscalationStage.idle) {
      await _scheduleStage(
        alarmId: AlarmConstants.stage1AlarmId,
        whenUtc: stage1At,
        nowUtc: nowUtc,
        title: l10n.appTitle,
        body: l10n.statusStage1Gentle,
        isUrgent: false,
      );
    }

    if (cycle.currentStage == EscalationStage.idle ||
        cycle.currentStage == EscalationStage.stage1Gentle) {
      await _scheduleStage(
        alarmId: AlarmConstants.stage2AlarmId,
        whenUtc: stage2At,
        nowUtc: nowUtc,
        title: l10n.appTitle,
        body: l10n.statusStage2Reminder,
        isUrgent: false,
      );
    }

    if (cycle.currentStage == EscalationStage.idle ||
        cycle.currentStage == EscalationStage.stage1Gentle ||
        cycle.currentStage == EscalationStage.stage2Reminder) {
      await _scheduleStage(
        alarmId: AlarmConstants.stage3AlarmId,
        whenUtc: stage3At,
        nowUtc: nowUtc,
        title: l10n.appTitle,
        body: l10n.statusStage3Urgent,
        isUrgent: true,
      );
    }

    await _scheduleStage(
      alarmId: AlarmConstants.emergencyAlarmId,
      whenUtc: emergencyAt,
      nowUtc: nowUtc,
      title: l10n.appTitle,
      body: l10n.statusEscalatedEmergency,
      isUrgent: true,
    );
  }

  Future<void> _createAlarmNotificationChannels() async {
    try {
      final android = _notifications.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      if (android == null) return;

      await android.createNotificationChannel(
        AndroidNotificationChannel(
          AlarmConstants.gentleAlarmChannelId,
          'منبه الاطمئنان اليومي',
          description: 'رنين منبه طمّني اليومي عبر قناة المنبهات (Alarm)',
          importance: Importance.max,
          playSound: true,
          enableVibration: true,
          audioAttributesUsage: AudioAttributesUsage.alarm,
          vibrationPattern: Int64List.fromList(<int>[0, 450, 650, 450, 1100]),
        ),
      );
      await android.createNotificationChannel(
        AndroidNotificationChannel(
          AlarmConstants.urgentAlarmChannelId,
          'منبه الطوارئ والتصعيد العاجل',
          description: 'رنين قوي ومستمر عند التأخر عن تأكيد الاطمئنان أو استغاثة SOS',
          importance: Importance.max,
          playSound: true,
          enableVibration: true,
          audioAttributesUsage: AudioAttributesUsage.alarm,
          vibrationPattern:
              Int64List.fromList(<int>[0, 700, 300, 700, 300, 700, 500]),
        ),
      );
    } catch (error, stackTrace) {
      AppLogger.error(
        _logTag,
        'Failed creating Android alarm notification channels',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  Future<void> _scheduleStage({
    required int alarmId,
    required DateTime whenUtc,
    required DateTime nowUtc,
    required String title,
    required String body,
    required bool isUrgent,
  }) async {
    final effectiveUtc = whenUtc.isAfter(nowUtc)
        ? whenUtc
        : nowUtc.add(const Duration(seconds: 2));

    try {
      final tzScheduled = tz.TZDateTime.from(effectiveUtc, tz.UTC);
      // Android Notification.FLAG_INSISTENT (4) loops the ringtone continuously like an alarm clock.
      final insistentFlag = Int32List.fromList(<int>[4]);
      final details = NotificationDetails(
        android: AndroidNotificationDetails(
          isUrgent
              ? AlarmConstants.urgentAlarmChannelId
              : AlarmConstants.gentleAlarmChannelId,
          isUrgent ? 'منبه الطوارئ والتصعيد العاجل' : 'منبه الاطمئنان اليومي',
          importance: Importance.max,
          priority: Priority.max,
          category: AndroidNotificationCategory.alarm,
          audioAttributesUsage: AudioAttributesUsage.alarm,
          playSound: true,
          enableVibration: true,
          fullScreenIntent: true,
          ongoing: isUrgent,
          autoCancel: !isUrgent,
          additionalFlags: insistentFlag,
          vibrationPattern: isUrgent
              ? Int64List.fromList(<int>[0, 700, 300, 700, 300, 700])
              : Int64List.fromList(<int>[0, 450, 650, 450]),
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentSound: true,
          interruptionLevel: InterruptionLevel.timeSensitive,
        ),
      );

      await _notifications.zonedSchedule(
        id: alarmId,
        title: title,
        body: body,
        scheduledDate: tzScheduled,
        notificationDetails: details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        payload: alarmId.toString(),
      );

      if (_isAndroid) {
        await scheduleAndroidExactWakeAlarm(
          whenLocal: effectiveUtc.toLocal(),
          alarmId: alarmId,
        );
      }
    } catch (error, stackTrace) {
      AppLogger.error(
        _logTag,
        'Failed to schedule exact alarmId=$alarmId at $effectiveUtc',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  @override
  Future<void> cancelCycleAlarms() async {
    const baseIds = <int>[
      AlarmConstants.stage1AlarmId,
      AlarmConstants.stage2AlarmId,
      AlarmConstants.stage3AlarmId,
      AlarmConstants.emergencyAlarmId,
    ];

    for (var slotIdx = 0; slotIdx <= AlarmConstants.maxDailyAlarmSlots; slotIdx++) {
      for (final baseId in baseIds) {
        final id = slotIdx == 0
            ? baseId
            : AlarmConstants.stageAlarmIdForSlot(slotIdx, baseId);
        try {
          await _notifications.cancel(id: id);
        } catch (error, stackTrace) {
          AppLogger.error(
            _logTag,
            'Failed to cancel notification id=$id',
            error: error,
            stackTrace: stackTrace,
          );
        }
        if (_isAndroid) {
          try {
            await cancelAndroidExactWakeAlarm(id);
          } catch (error, stackTrace) {
            AppLogger.error(
              _logTag,
              'Failed to cancel AndroidAlarmManager id=$id',
              error: error,
              stackTrace: stackTrace,
            );
          }
        }
      }
    }
  }

  /// Pre-schedules ALL configured daily slots in native Android AlarmManager + exact notifications.
  Future<void> scheduleAllDailySlots({
    required AlarmScheduleConfig schedule,
    required CheckInCycle activeCycle,
    required DateTime now,
  }) async {
    await initialize();
    await cancelCycleAlarms();
    if (!schedule.isEnabled) return;

    final l10n = lookupAppLocalizations(_fallbackLocale);
    final nowUtc = now.toUtc();
    final localNow = now.toLocal();

    // 1. Schedule remaining stages of the active cycle if not acknowledged.
    if (activeCycle.currentStage != EscalationStage.acknowledged &&
        activeCycle.currentStage != EscalationStage.escalatedEmergency) {
      await scheduleCycleAlarms(cycle: activeCycle, policy: schedule.policy);
    }

    // 2. Schedule every upcoming slot occurrence across today & tomorrow (up to 12 slots/day).
    var slotIndex = 1;
    for (final slot in schedule.slots) {
      if (slotIndex > AlarmConstants.maxDailyAlarmSlots) break;
      var candidateLocal = DateTime(
        localNow.year,
        localNow.month,
        localNow.day,
        slot.hour,
        slot.minute,
      );
      if (!candidateLocal.isAfter(localNow)) {
        candidateLocal = candidateLocal.add(const Duration(days: 1));
      }
      final candidateUtc = candidateLocal.toUtc();
      // Skip if identical to the active non-acknowledged cycle already scheduled at slotIndex=0.
      if (activeCycle.currentStage != EscalationStage.acknowledged &&
          activeCycle.scheduledAt.toUtc().difference(candidateUtc).abs() <
              const Duration(minutes: 1)) {
        continue;
      }

      final stage1At = candidateUtc;
      final stage2At = stage1At.add(schedule.policy.stage1Duration);
      final stage3At = stage2At.add(schedule.policy.stage2Duration);
      final emergencyAt = stage3At.add(schedule.policy.stage3Duration);

      await _scheduleStage(
        alarmId: AlarmConstants.stageAlarmIdForSlot(
          slotIndex,
          AlarmConstants.stage1AlarmId,
        ),
        whenUtc: stage1At,
        nowUtc: nowUtc,
        title: l10n.appTitle,
        body: l10n.statusStage1Gentle,
        isUrgent: false,
      );
      await _scheduleStage(
        alarmId: AlarmConstants.stageAlarmIdForSlot(
          slotIndex,
          AlarmConstants.stage2AlarmId,
        ),
        whenUtc: stage2At,
        nowUtc: nowUtc,
        title: l10n.appTitle,
        body: l10n.statusStage2Reminder,
        isUrgent: false,
      );
      await _scheduleStage(
        alarmId: AlarmConstants.stageAlarmIdForSlot(
          slotIndex,
          AlarmConstants.stage3AlarmId,
        ),
        whenUtc: stage3At,
        nowUtc: nowUtc,
        title: l10n.appTitle,
        body: l10n.statusStage3Urgent,
        isUrgent: true,
      );
      await _scheduleStage(
        alarmId: AlarmConstants.stageAlarmIdForSlot(
          slotIndex,
          AlarmConstants.emergencyAlarmId,
        ),
        whenUtc: emergencyAt,
        nowUtc: nowUtc,
        title: l10n.appTitle,
        body: l10n.statusEscalatedEmergency,
        isUrgent: true,
      );
      slotIndex++;
    }
  }

  @override
  Future<void> scheduleUpcomingSlotAlarm({
    required DateTime nextSlotUtc,
    required EscalationPolicy policy,
  }) async {
    await initialize();
    final l10n = lookupAppLocalizations(_fallbackLocale);
    final nowUtc = DateTime.now().toUtc();
    final stage1At = nextSlotUtc.toUtc();
    final stage2At = stage1At.add(policy.stage1Duration);
    final stage3At = stage2At.add(policy.stage2Duration);
    final emergencyAt = stage3At.add(policy.stage3Duration);

    await _scheduleStage(
      alarmId: AlarmConstants.stageAlarmIdForSlot(1, AlarmConstants.stage1AlarmId),
      whenUtc: stage1At,
      nowUtc: nowUtc,
      title: l10n.appTitle,
      body: l10n.statusStage1Gentle,
      isUrgent: false,
    );
    await _scheduleStage(
      alarmId: AlarmConstants.stageAlarmIdForSlot(1, AlarmConstants.stage2AlarmId),
      whenUtc: stage2At,
      nowUtc: nowUtc,
      title: l10n.appTitle,
      body: l10n.statusStage2Reminder,
      isUrgent: false,
    );
    await _scheduleStage(
      alarmId: AlarmConstants.stageAlarmIdForSlot(1, AlarmConstants.stage3AlarmId),
      whenUtc: stage3At,
      nowUtc: nowUtc,
      title: l10n.appTitle,
      body: l10n.statusStage3Urgent,
      isUrgent: true,
    );
    await _scheduleStage(
      alarmId: AlarmConstants.stageAlarmIdForSlot(1, AlarmConstants.emergencyAlarmId),
      whenUtc: emergencyAt,
      nowUtc: nowUtc,
      title: l10n.appTitle,
      body: l10n.statusEscalatedEmergency,
      isUrgent: true,
    );
  }

  @override
  Future<AlarmPermissionStatus> checkPermissions() async {
    if (!_isAndroid) {
      return const AlarmPermissionStatus.allGranted();
    }

    var notifications = false;
    var exactAlarms = false;
    var batteryIgnored = false;

    try {
      final android = _notifications.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      notifications = await android?.areNotificationsEnabled() ?? false;
      exactAlarms = await android?.canScheduleExactNotifications() ?? false;
    } catch (error, stackTrace) {
      AppLogger.error(
        _logTag,
        'Failed to check notification/exact alarm permissions',
        error: error,
        stackTrace: stackTrace,
      );
    }

    try {
      batteryIgnored = await Permission.ignoreBatteryOptimizations.isGranted;
    } catch (error, stackTrace) {
      AppLogger.error(
        _logTag,
        'Failed to check battery optimization exemption',
        error: error,
        stackTrace: stackTrace,
      );
    }

    return AlarmPermissionStatus(
      notificationsGranted: notifications,
      exactAlarmGranted: exactAlarms,
      batteryOptimizationIgnored: batteryIgnored,
    );
  }

  @override
  Future<bool> requestNotificationsPermission() async {
    if (!_isAndroid) return true;
    try {
      final android = _notifications.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      return await android?.requestNotificationsPermission() ?? false;
    } catch (error, stackTrace) {
      AppLogger.error(
        _logTag,
        'Failed to request notifications permission',
        error: error,
        stackTrace: stackTrace,
      );
      return false;
    }
  }

  @override
  Future<bool> requestExactAlarmPermission() async {
    if (!_isAndroid) return true;
    try {
      final android = _notifications.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      return await android?.requestExactAlarmsPermission() ?? false;
    } catch (error, stackTrace) {
      AppLogger.error(
        _logTag,
        'Failed to request exact alarm permission',
        error: error,
        stackTrace: stackTrace,
      );
      return false;
    }
  }

  @override
  Future<bool> requestBatteryOptimizationExemption() async {
    if (!_isAndroid) return true;
    try {
      final status = await Permission.ignoreBatteryOptimizations.request();
      return status.isGranted;
    } catch (error, stackTrace) {
      AppLogger.error(
        _logTag,
        'Failed to request battery optimization exemption',
        error: error,
        stackTrace: stackTrace,
      );
      return false;
    }
  }
}
