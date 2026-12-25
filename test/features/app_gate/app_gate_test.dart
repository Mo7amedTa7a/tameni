import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:tameni/app.dart';
import 'package:tameni/core/constants/storage_keys.dart';
import 'package:tameni/core/network/tameni_api_client.dart';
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
import 'package:tameni/features/alarm_engine/presentation/screens/full_screen_alarm_wake_screen.dart';
import 'package:tameni/features/app_gate/data/services/app_info_service.dart';
import 'package:tameni/features/app_gate/data/services/clock_drift_service.dart';
import 'package:tameni/features/app_gate/domain/services/biometric_auth_service.dart';
import 'package:tameni/features/app_gate/domain/services/version_comparator.dart';
import 'package:tameni/features/app_gate/presentation/providers/app_gate_providers.dart';
import 'package:tameni/features/app_gate/presentation/screens/app_status_screen.dart';
import 'package:tameni/features/app_gate/presentation/screens/biometric_lock_screen.dart';
import 'package:tameni/features/app_gate/presentation/screens/clock_warning_screen.dart';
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

class _FakeBiometricService implements BiometricAuthService {
  bool available = true;
  bool authenticateResult = true;
  int authenticateCalls = 0;

  @override
  Future<bool> authenticate({required String localizedReason}) async {
    authenticateCalls++;
    return authenticateResult;
  }

  @override
  Future<bool> isBiometricAvailable() async => available;
}

class _FakeGateHttpClient extends http.BaseClient {
  bool simulateOffline = false;
  DateTime serverTimeUtc = DateTime.utc(2026, 12, 25, 12, 0);
  bool maintenanceMode = false;
  String maintenanceMessage = '';
  String minSupportedVersion = '1.0.0';
  String latestAppVersion = '1.0.0';

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    if (simulateOffline) {
      throw const SocketException('Offline');
    }

    if (request.url.path.endsWith('/ping')) {
      return http.StreamedResponse(
        Stream<List<int>>.value(
          utf8.encode(
            jsonEncode(<String, dynamic>{
              'status': 'ok',
              'serverTimeUtc': serverTimeUtc.toIso8601String(),
              'epochMs': serverTimeUtc.millisecondsSinceEpoch,
            }),
          ),
        ),
        200,
      );
    }

    if (request.url.path.endsWith('/app-info')) {
      return http.StreamedResponse(
        Stream<List<int>>.value(
          utf8.encode(
            jsonEncode(<String, dynamic>{
              'status': 'ok',
              'maintenanceMode': maintenanceMode,
              'maintenanceMessage': maintenanceMessage,
              'minSupportedVersion': minSupportedVersion,
              'latestAppVersion': latestAppVersion,
              'serverTimeUtc': serverTimeUtc.toIso8601String(),
            }),
          ),
        ),
        200,
      );
    }

    return http.StreamedResponse(const Stream<List<int>>.empty(), 404);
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

class _FixedHeartbeatService extends DeviceHeartbeatService {
  _FixedHeartbeatService(SecureKeyValueStore store)
      : super(
          localDataSource: AlarmScheduleLocalDataSource(secureStorage: store),
        );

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
  group('VersionComparator', () {
    test('compares semantic versions accurately', () {
      expect(VersionComparator.isVersionLower('1.0.0', '1.0.1'), isTrue);
      expect(VersionComparator.isVersionLower('1.0.0', '2.0.0'), isTrue);
      expect(VersionComparator.isVersionLower('1.2.3+45', '1.2.3'), isFalse);
      expect(VersionComparator.isVersionLower('2.1.0', '1.9.9'), isFalse);
    });
  });

  group('ClockDriftService & AppInfoService', () {
    test('detects clock drift > 2m and fails open offline', () async {
      final fakeHttp = _FakeGateHttpClient()
        ..serverTimeUtc = DateTime.utc(2026, 12, 25, 12, 0);
      final api = TameniApiClient(
        baseUrl: 'https://tameni-theta.vercel.app/api/v1',
        httpClient: fakeHttp,
      );

      final driftedService = ClockDriftService(
        apiClient: api,
        nowProvider: () => DateTime.utc(2026, 12, 25, 12, 5),
      );
      final drifted = await driftedService.checkClockDrift();
      expect(drifted.isChecked, isTrue);
      expect(drifted.hasDrift, isTrue);
      expect(drifted.driftMinutes, 5);

      final syncedService = ClockDriftService(
        apiClient: api,
        nowProvider: () => DateTime.utc(2026, 12, 25, 12, 1),
      );
      final synced = await syncedService.checkClockDrift();
      expect(synced.isChecked, isTrue);
      expect(synced.hasDrift, isFalse);

      fakeHttp.simulateOffline = true;
      final offline = await driftedService.checkClockDrift();
      expect(offline.isChecked, isFalse);
      expect(offline.hasDrift, isFalse);
    });

    test('detects maintenance mode and required update, fails open offline',
        () async {
      final fakeHttp = _FakeGateHttpClient()
        ..maintenanceMode = true
        ..maintenanceMessage = 'صيانة قصيرة'
        ..minSupportedVersion = '1.5.0'
        ..latestAppVersion = '1.6.0';
      final api = TameniApiClient(
        baseUrl: 'https://tameni-theta.vercel.app/api/v1',
        httpClient: fakeHttp,
      );
      final infoService = AppInfoService(apiClient: api, currentVersion: '1.0.0');

      final status = await infoService.checkAppStatus();
      expect(status.isMaintenanceMode, isTrue);
      expect(status.maintenanceMessage, 'صيانة قصيرة');
      expect(status.requiresUpdate, isTrue);

      fakeHttp.simulateOffline = true;
      final offlineStatus = await infoService.checkAppStatus();
      expect(offlineStatus.isMaintenanceMode, isFalse);
      expect(offlineStatus.requiresUpdate, isFalse);
    });
  });

  group('AppGateWrapper senior safety & caregiver biometric lock', () {
    testWidgets(
      'shows ClockWarningScreen on drift, allows Elder bypass, and NEVER blocks active Elder alarm',
      (tester) async {
        final store = _InMemoryStore();
        final fakeHttp = _FakeGateHttpClient()
          ..serverTimeUtc = DateTime.utc(2026, 12, 25, 12, 0);
        final api = TameniApiClient(
          baseUrl: 'https://tameni-theta.vercel.app/api/v1',
          httpClient: fakeHttp,
        );
        final localNow = DateTime.utc(2026, 12, 25, 12, 7);

        final container = ProviderContainer(
          overrides: [
            secureStorageProvider.overrideWithValue(store),
            clockProvider.overrideWithValue(() => localNow),
            tameniApiClientProvider.overrideWithValue(api),
            biometricAuthServiceProvider.overrideWithValue(
              _FakeBiometricService(),
            ),
            exactAlarmSchedulerProvider.overrideWithValue(_NoOpScheduler()),
            alarmFeedbackServiceProvider.overrideWithValue(_NoOpFeedback()),
            deviceHeartbeatServiceProvider.overrideWithValue(
              _FixedHeartbeatService(store),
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

        // 1. Clock drift warning appears clearly.
        expect(find.byType(ClockWarningScreen), findsOneWidget);

        // 2. Active Stage 1 alarm MUST immediately override ClockWarningScreen!
        await container.read(alarmEngineProvider.notifier).triggerStage1Now();
        await tester.pumpAndSettle();
        expect(find.byType(FullScreenAlarmWakeScreen), findsOneWidget);

        // 3. Confirming alarm returns to normal gate flow, and Elder can bypass clock warning.
        await container.read(alarmEngineProvider.notifier).confirmSafeFromAlarm();
        await tester.pumpAndSettle();
        expect(find.byType(ClockWarningScreen), findsOneWidget);

        final continueBtn = find.byKey(
          const Key('app_gate_clock_continue_button'),
        );
        await tester.ensureVisible(continueBtn);
        await tester.tap(continueBtn);
        await tester.pumpAndSettle();
        expect(find.text('تم التأكيد اليوم بنجاح'), findsOneWidget);
      },
    );

    testWidgets(
      'protects Caregiver Mode with BiometricLockScreen while keeping Elder Mode immediately open',
      (tester) async {
        final store = _InMemoryStore();
        await store.write(key: StorageKeys.biometricLockEnabled, value: 'true');

        final fakeBio = _FakeBiometricService()
          ..available = true
          ..authenticateResult = true;
        final fixedNow = DateTime.utc(2026, 12, 25, 10, 0);

        final container = ProviderContainer(
          overrides: [
            secureStorageProvider.overrideWithValue(store),
            clockProvider.overrideWithValue(() => fixedNow),
            tameniApiClientProvider.overrideWithValue(
              TameniApiClient(baseUrl: ''),
            ),
            biometricAuthServiceProvider.overrideWithValue(fakeBio),
            exactAlarmSchedulerProvider.overrideWithValue(_NoOpScheduler()),
            alarmFeedbackServiceProvider.overrideWithValue(_NoOpFeedback()),
            deviceHeartbeatServiceProvider.overrideWithValue(
              _FixedHeartbeatService(store),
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

        // 1. Elder Mode opens immediately without biometric challenge.
        expect(find.byType(BiometricLockScreen), findsNothing);
        expect(find.text('أنا بخير — تأكيد الاطمئنان'), findsOneWidget);

        // 2. Pair a caregiver and switch to Caregiver Mode -> BiometricLockScreen appears.
        final pairingCtrl = container.read(pairingControllerProvider.notifier);
        await pairingCtrl.generateNewToken();
        final otp =
            container.read(pairingControllerProvider).valueOrNull!.activeToken!.otpCode;
        await pairingCtrl.verifyOtp(otpCode: otp, caregiverName: 'أحمد');
        await pairingCtrl.switchMode(AppMode.caregiver);
        await tester.pumpAndSettle();

        expect(find.byType(BiometricLockScreen), findsOneWidget);
        expect(find.text('لوحة المتابع محمية بالبصمة'), findsOneWidget);

        // 3. Authenticate with biometrics -> unlocks Caregiver Dashboard!
        await tester.tap(
          find.byKey(const Key('app_gate_biometric_unlock_button')),
        );
        await tester.pumpAndSettle();
        expect(fakeBio.authenticateCalls, 1);
        expect(find.byType(BiometricLockScreen), findsNothing);
        expect(find.text('القفل البيومتري للوحة المتابع'), findsOneWidget);
        expect(find.byType(AppStatusScreen), findsNothing);
      },
    );
  });
}
