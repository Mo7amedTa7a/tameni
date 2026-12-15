import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tameni/app.dart';
import 'package:tameni/core/theme/app_colors.dart';
import 'package:tameni/core/theme/app_dimensions.dart';
import 'package:tameni/core/theme/app_theme.dart';
import 'package:tameni/core/utils/core_providers.dart';
import 'package:tameni/core/utils/secure_storage_service.dart';
import 'package:tameni/features/alarm_engine/data/datasources/alarm_schedule_local_data_source.dart';
import 'package:tameni/features/alarm_engine/data/services/device_heartbeat_service.dart';
import 'package:tameni/features/alarm_engine/domain/entities/alarm_permission_status.dart';
import 'package:tameni/features/alarm_engine/domain/entities/check_in_cycle.dart';
import 'package:tameni/features/alarm_engine/domain/entities/device_heartbeat.dart';
import 'package:tameni/features/alarm_engine/domain/entities/escalation_policy.dart';
import 'package:tameni/features/alarm_engine/domain/services/alarm_feedback_service.dart';
import 'package:tameni/features/alarm_engine/domain/services/exact_alarm_scheduler.dart';
import 'package:tameni/features/alarm_engine/presentation/providers/alarm_engine_providers.dart';

class _TestSecureStore implements SecureKeyValueStore {
  final Map<String, String> _data = <String, String>{};

  @override
  Future<bool> containsKey({required String key}) async => _data.containsKey(key);

  @override
  Future<void> delete({required String key}) async => _data.remove(key);

  @override
  Future<String?> read({required String key}) async => _data[key];

  @override
  Future<void> write({required String key, required String value}) async {
    _data[key] = value;
  }
}

class _NoOpScheduler implements ExactAlarmScheduler {
  @override
  Future<void> cancelCycleAlarms() async {}

  @override
  Future<AlarmPermissionStatus> checkPermissions() async =>
      const AlarmPermissionStatus.allGranted();

  @override
  Future<void> initialize() async {}

  @override
  Future<bool> requestBatteryOptimizationExemption() async => true;

  @override
  Future<bool> requestExactAlarmPermission() async => true;

  @override
  Future<bool> requestNotificationsPermission() async => true;

  @override
  Future<void> scheduleCycleAlarms({
    required CheckInCycle cycle,
    required EscalationPolicy policy,
  }) async {}

  @override
  Future<void> scheduleUpcomingSlotAlarm({
    required DateTime nextSlotUtc,
    required EscalationPolicy policy,
  }) async {}
}

class _NoOpFeedback implements AlarmFeedbackService {
  @override
  Future<void> playConfirmationFeedback() async {}

  @override
  Future<void> playGentleAlarm() async {}

  @override
  Future<void> playUrgentAlarm() async {}

  @override
  Future<void> stopAlarm() async {}
}

class _StaticHeartbeatService extends DeviceHeartbeatService {
  _StaticHeartbeatService(SecureKeyValueStore store)
      : super(localDataSource: AlarmScheduleLocalDataSource(secureStorage: store));

  @override
  Future<DeviceHeartbeat> captureHeartbeat({DateTime? now}) async {
    return DeviceHeartbeat(
      batteryPercent: 85,
      isOnline: true,
      recordedAt: (now ?? DateTime.now()).toUtc(),
    );
  }
}

void main() {
  group('AppColors & AppDimensions (senior-ux-ui compliance)', () {
    test('matches exact color tokens from senior-ux-ui skill', () {
      expect(AppColors.backgroundSurface, const Color(0xFFFAF8F5));
      expect(AppColors.cardSurface, const Color(0xFFFFFFFF));
      expect(AppColors.cardBorder, const Color(0xFFE5E0D8));
      expect(AppColors.primaryText, const Color(0xFF1E242B));
      expect(AppColors.primarySafe, const Color(0xFF0F766E));
      expect(AppColors.warningAmber, const Color(0xFFD97706));
      expect(AppColors.emergencyRed, const Color(0xFFDC2626));
    });

    test('enforces elder touch targets and typography minimums', () {
      expect(AppDimensions.elderMinTouchTarget, greaterThanOrEqualTo(64.0));
      expect(
        AppDimensions.elderPrimaryButtonMinHeight,
        greaterThanOrEqualTo(96.0),
      );
      expect(AppDimensions.minInteractiveSpacing, greaterThanOrEqualTo(16.0));

      final theme = AppTheme.elderLight;
      expect(theme.textTheme.bodyMedium?.fontSize, greaterThanOrEqualTo(20.0));
      expect(theme.textTheme.bodySmall?.fontSize, greaterThanOrEqualTo(20.0));
      expect(theme.textTheme.headlineLarge?.fontSize, greaterThanOrEqualTo(28.0));
      expect(theme.textTheme.displayLarge?.fontSize, 36.0);
      expect(theme.textTheme.labelLarge?.fontSize, 24.0);
      expect(theme.textTheme.labelLarge?.fontWeight, FontWeight.w700);
    });
  });

  group('TameniApp RTL & offline Cairo rendering', () {
    testWidgets('renders Arabic RTL layout without overflow at 1.5x text scale', (
      tester,
    ) async {
      final store = _TestSecureStore();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            secureStorageProvider.overrideWithValue(store),
            exactAlarmSchedulerProvider.overrideWithValue(_NoOpScheduler()),
            alarmFeedbackServiceProvider.overrideWithValue(_NoOpFeedback()),
            deviceHeartbeatServiceProvider.overrideWithValue(
              _StaticHeartbeatService(store),
            ),
          ],
          child: const MediaQuery(
            data: MediaQueryData(textScaler: TextScaler.linear(1.5)),
            child: TameniApp(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final scaffoldFinder = find.byType(Scaffold);
      expect(scaffoldFinder, findsOneWidget);

      final scaffoldContext = tester.element(scaffoldFinder);
      expect(Directionality.of(scaffoldContext), TextDirection.rtl);
      expect(find.text('طمّني'), findsOneWidget);
      expect(find.text('أنا بخير — تأكيد الاطمئنان'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
