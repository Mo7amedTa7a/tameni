import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tameni/app.dart';
import 'package:tameni/core/network/tameni_api_client.dart';
import 'package:tameni/core/utils/core_providers.dart';
import 'package:tameni/core/utils/secure_storage_service.dart';
import 'package:tameni/features/alarm_engine/data/datasources/alarm_schedule_local_data_source.dart';
import 'package:tameni/features/alarm_engine/data/services/device_heartbeat_service.dart';
import 'package:tameni/features/alarm_engine/domain/entities/alarm_permission_status.dart';
import 'package:tameni/features/alarm_engine/domain/entities/check_in_cycle.dart';
import 'package:tameni/features/alarm_engine/domain/entities/device_heartbeat.dart';
import 'package:tameni/features/alarm_engine/domain/entities/escalation_policy.dart';
import 'package:tameni/features/alarm_engine/domain/entities/escalation_stage.dart';
import 'package:tameni/features/alarm_engine/domain/services/alarm_feedback_service.dart';
import 'package:tameni/features/alarm_engine/domain/services/exact_alarm_scheduler.dart';
import 'package:tameni/features/alarm_engine/presentation/providers/alarm_engine_providers.dart';
import 'package:tameni/features/alarm_engine/presentation/screens/full_screen_alarm_wake_screen.dart';
import 'package:tameni/features/pairing/domain/entities/app_mode.dart';
import 'package:tameni/features/pairing/presentation/providers/pairing_providers.dart';

class _InMemoryStore implements SecureKeyValueStore {
  final Map<String, String> _backing = <String, String>{};

  @override
  Future<bool> containsKey({required String key}) async =>
      _backing.containsKey(key);

  @override
  Future<void> delete({required String key}) async => _backing.remove(key);

  @override
  Future<String?> read({required String key}) async => _backing[key];

  @override
  Future<void> write({required String key, required String value}) async {
    _backing[key] = value;
  }
}

class _SpyAlarmScheduler implements ExactAlarmScheduler {
  int scheduleCalls = 0;
  int cancelCalls = 0;

  @override
  Future<void> initialize() async {}

  @override
  Future<void> scheduleCycleAlarms({
    required CheckInCycle cycle,
    required EscalationPolicy policy,
  }) async {
    scheduleCalls++;
  }

  @override
  Future<void> scheduleUpcomingSlotAlarm({
    required DateTime nextSlotUtc,
    required EscalationPolicy policy,
  }) async {}

  @override
  Future<void> cancelCycleAlarms() async {
    cancelCalls++;
  }

  @override
  Future<AlarmPermissionStatus> checkPermissions() async =>
      const AlarmPermissionStatus.allGranted();

  @override
  Future<bool> requestBatteryOptimizationExemption() async => true;

  @override
  Future<bool> requestExactAlarmPermission() async => true;

  @override
  Future<bool> requestNotificationsPermission() async => true;
}

class _SpyFeedbackService implements AlarmFeedbackService {
  int gentlePlayed = 0;
  int confirmationPlayed = 0;

  @override
  Future<void> playConfirmationFeedback() async {
    confirmationPlayed++;
  }

  @override
  Future<void> playGentleAlarm() async {
    gentlePlayed++;
  }

  @override
  Future<void> playUrgentAlarm() async {}

  @override
  Future<void> stopAlarm() async {}
}

class _LowBatteryHeartbeatService extends DeviceHeartbeatService {
  _LowBatteryHeartbeatService(SecureKeyValueStore store)
      : super(
          localDataSource: AlarmScheduleLocalDataSource(secureStorage: store),
        );

  @override
  Future<DeviceHeartbeat> captureHeartbeat({DateTime? now}) async {
    return DeviceHeartbeat(
      batteryPercent: 12,
      isOnline: true,
      recordedAt: (now ?? DateTime.now()).toUtc(),
    );
  }
}

void main() {
  testWidgets(
    'Elder alarm wake check-in + OTP pairing unlocks Caregiver Dashboard with <15% battery alert',
    (tester) async {
      final store = _InMemoryStore();
      final spyScheduler = _SpyAlarmScheduler();
      final spyFeedback = _SpyFeedbackService();
      final fixedNow = DateTime.utc(2026, 12, 15, 8, 0);

      final container = ProviderContainer(
        overrides: [
          secureStorageProvider.overrideWithValue(store),
          clockProvider.overrideWithValue(() => fixedNow),
          exactAlarmSchedulerProvider.overrideWithValue(spyScheduler),
          alarmFeedbackServiceProvider.overrideWithValue(spyFeedback),
          deviceHeartbeatServiceProvider.overrideWithValue(
            _LowBatteryHeartbeatService(store),
          ),
          tameniApiClientProvider.overrideWithValue(
            TameniApiClient(baseUrl: ''),
          ),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const TameniApp(),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Elder Home renders in Arabic RTL with single primary action.
      expect(find.text('في انتظار موعد الاطمئنان اليومي'), findsOneWidget);
      expect(find.text('أنا بخير — تأكيد الاطمئنان'), findsOneWidget);

      // 2. Trigger Stage 1 alarm -> FullScreenAlarmWakeScreen appears immediately.
      await container.read(alarmEngineProvider.notifier).triggerStage1Now();
      await tester.pumpAndSettle();
      expect(find.byType(FullScreenAlarmWakeScreen), findsOneWidget);
      expect(find.text('حان وقت الاطمئنان اليومي'), findsOneWidget);
      expect(spyFeedback.gentlePlayed, 1);

      // 3. Elder taps massive check-in button -> transitions to ACKNOWLEDGED & cancels alarms.
      final confirmBtn = find.byKey(const Key('elder_wake_confirm_button'));
      expect(confirmBtn, findsOneWidget);
      await tester.ensureVisible(confirmBtn);
      await tester.pumpAndSettle();
      await tester.tap(confirmBtn);
      await tester.pumpAndSettle();
      expect(
        container.read(alarmEngineProvider).valueOrNull?.cycle.currentStage,
        EscalationStage.acknowledged,
      );
      expect(find.text('تم التأكيد اليوم بنجاح'), findsOneWidget);
      expect(spyScheduler.cancelCalls, greaterThanOrEqualTo(1));
      expect(spyFeedback.confirmationPlayed, 1);

      // 4. Switch to Caregiver Mode before pairing -> RBAC lock screen appears.
      await container
          .read(pairingControllerProvider.notifier)
          .switchMode(AppMode.caregiver);
      await tester.pumpAndSettle();
      expect(find.text('الوصول مقيد بالربط الآمن (RBAC)'), findsOneWidget);

      // 5. Generate cryptographic OTP & verify pairing -> Caregiver Dashboard unlocks.
      final pairingCtrl = container.read(pairingControllerProvider.notifier);
      await pairingCtrl.generateNewToken();
      final token = container.read(pairingControllerProvider).valueOrNull!.activeToken!;
      await pairingCtrl.verifyOtp(otpCode: token.otpCode, caregiverName: 'محمد');
      await tester.pumpAndSettle();

      // Low-battery <15% warning and Caregiver cards are visible.
      expect(
        find.text('تنبيه: بطارية هاتف كبير السن منخفضة (أقل من 15%).'),
        findsOneWidget,
      );
      expect(find.text('الخصوصية والموقع الجغرافي'), findsOneWidget);
      expect(find.text('جهات اتصال الطوارئ (E.164)'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
