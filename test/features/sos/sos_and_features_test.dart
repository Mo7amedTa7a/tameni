import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tameni/app.dart';
import 'package:tameni/core/network/tameni_api_client.dart';
import 'package:tameni/core/theme/app_theme.dart';
import 'package:tameni/core/utils/core_providers.dart';
import 'package:tameni/core/utils/secure_storage_service.dart';
import 'package:tameni/features/account/presentation/screens/account_profile_screen.dart';
import 'package:tameni/features/alarm_engine/data/datasources/alarm_schedule_local_data_source.dart';
import 'package:tameni/features/alarm_engine/data/services/device_heartbeat_service.dart';
import 'package:tameni/features/alarm_engine/domain/entities/alarm_permission_status.dart';
import 'package:tameni/features/alarm_engine/domain/entities/check_in_cycle.dart';
import 'package:tameni/features/alarm_engine/domain/entities/device_heartbeat.dart';
import 'package:tameni/features/alarm_engine/domain/entities/escalation_policy.dart';
import 'package:tameni/features/alarm_engine/domain/services/alarm_feedback_service.dart';
import 'package:tameni/features/alarm_engine/domain/services/exact_alarm_scheduler.dart';
import 'package:tameni/features/alarm_engine/presentation/providers/alarm_engine_providers.dart';
import 'package:tameni/features/app_gate/domain/services/biometric_auth_service.dart';
import 'package:tameni/features/app_gate/presentation/providers/app_gate_providers.dart';
import 'package:tameni/features/donations/presentation/screens/donations_screen.dart';
import 'package:tameni/features/extras/presentation/screens/onboarding_guide_screen.dart';
import 'package:tameni/features/extras/presentation/screens/privacy_policy_screen.dart';
import 'package:tameni/features/sos/data/services/geolocator_emergency_location_service.dart';
import 'package:tameni/features/sos/domain/entities/emergency_coordinates.dart';
import 'package:tameni/features/sos/domain/entities/nearby_sos_alert.dart';
import 'package:tameni/features/sos/domain/services/emergency_location_service.dart';
import 'package:tameni/features/sos/domain/services/sos_quota_service.dart';
import 'package:tameni/features/sos/presentation/providers/sos_providers.dart';
import 'package:tameni/features/sos/presentation/screens/active_sos_screen.dart';
import 'package:tameni/features/sos/presentation/screens/nearby_sos_screen.dart';
import 'package:tameni/features/support/presentation/screens/support_tickets_screen.dart';
import 'package:tameni/l10n/app_localizations.dart';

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

class _NoOpBiometric implements BiometricAuthService {
  @override
  Future<bool> authenticate({required String localizedReason}) async => true;

  @override
  Future<bool> isBiometricAvailable() async => false;
}

class _FakeEmergencyLocation implements EmergencyLocationService {
  @override
  Future<EmergencyCoordinates?> captureLocationForActiveEmergency({
    required bool hasExplicitConsent,
    required bool isEmergencyActive,
  }) async {
    if (!hasExplicitConsent || !isEmergencyActive) return null;
    return EmergencyCoordinates(
      latitude: 30.0444,
      longitude: 31.2357,
      capturedAt: DateTime.utc(2026, 12, 25, 10, 0),
    );
  }

  @override
  Future<EmergencyCoordinates?> captureOneShotUserRequestedLocation() async {
    return EmergencyCoordinates(
      latitude: 30.0444,
      longitude: 31.2357,
      capturedAt: DateTime.utc(2026, 12, 25, 10, 0),
    );
  }
}

class _FixedHeartbeat extends DeviceHeartbeatService {
  _FixedHeartbeat(SecureKeyValueStore store)
      : super(
          localDataSource: AlarmScheduleLocalDataSource(secureStorage: store),
        );

  @override
  Future<DeviceHeartbeat> captureHeartbeat({DateTime? now}) async {
    return DeviceHeartbeat(
      batteryPercent: 90,
      isOnline: true,
      recordedAt: (now ?? DateTime.now()).toUtc(),
    );
  }
}

void main() {
  group('SosQuotaService & EmergencyLocationService privacy rules', () {
    test('enforces max 2 SOS alerts per rolling 24 hours', () {
      const quota = SosQuotaService(maxPerDay: 2);
      final now = DateTime.utc(2026, 12, 25, 18, 0);

      expect(quota.canTrigger(const <DateTime>[], now), isTrue);
      expect(
        quota.remainingToday(<DateTime>[now.subtract(const Duration(hours: 2))], now),
        1,
      );
      expect(
        quota.canTrigger(
          <DateTime>[
            now.subtract(const Duration(hours: 3)),
            now.subtract(const Duration(hours: 1)),
          ],
          now,
        ),
        isFalse,
      );
      // Old timestamp > 24h ago does not consume today's quota
      expect(
        quota.canTrigger(
          <DateTime>[
            now.subtract(const Duration(hours: 26)),
            now.subtract(const Duration(hours: 1)),
          ],
          now,
        ),
        isTrue,
      );
    });

    test('GeolocatorEmergencyLocationService refuses capture without consent or active emergency',
        () async {
      const service = GeolocatorEmergencyLocationService();
      expect(
        await service.captureLocationForActiveEmergency(
          hasExplicitConsent: false,
          isEmergencyActive: true,
        ),
        isNull,
      );
      expect(
        await service.captureLocationForActiveEmergency(
          hasExplicitConsent: true,
          isEmergencyActive: false,
        ),
        isNull,
      );
    });

    test('NearbySosAlert generates valid OpenStreetMap tile and Google Maps URLs', () {
      final alert = NearbySosAlert(
        sosId: 'sos_1',
        deviceName: 'هاتف الوالد',
        latitude: 30.0444,
        longitude: 31.2357,
        distanceMeters: 250,
        createdAt: DateTime.utc(2026, 12, 25, 10, 0),
      );
      expect(alert.googleMapsUrl, contains('30.0444,31.2357'));
      expect(alert.osmTileUrl, startsWith('https://tile.openstreetmap.org/15/'));
    });
  });

  group('SOS Countdown, Active SOS resolution, and secondary feature screens', () {
    testWidgets(
      'SOS button opens 3s cancellable sheet, activates ActiveSosScreen, and resolves cleanly',
      (tester) async {
        final store = _InMemoryStore();
        final fixedNow = DateTime.utc(2026, 12, 25, 10, 0);

        final container = ProviderContainer(
          overrides: [
            secureStorageProvider.overrideWithValue(store),
            clockProvider.overrideWithValue(() => fixedNow),
            tameniApiClientProvider.overrideWithValue(
              TameniApiClient(baseUrl: ''),
            ),
            biometricAuthServiceProvider.overrideWithValue(_NoOpBiometric()),
            emergencyLocationServiceProvider.overrideWithValue(
              _FakeEmergencyLocation(),
            ),
            exactAlarmSchedulerProvider.overrideWithValue(_NoOpScheduler()),
            alarmFeedbackServiceProvider.overrideWithValue(_NoOpFeedback()),
            deviceHeartbeatServiceProvider.overrideWithValue(
              _FixedHeartbeat(store),
            ),
          ],
        );
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const TameniApp(locale: Locale('ar')),
          ),
        );
        await tester.pumpAndSettle();

        // 1. Tap SOS button -> 3-second countdown sheet opens; tapping Cancel aborts SOS.
        final sosBtn = find.byKey(const Key('elder_home_sos_button'));
        await tester.ensureVisible(sosBtn);
        await tester.tap(sosBtn);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
        expect(
          find.byKey(const Key('sos_countdown_cancel_button')),
          findsOneWidget,
        );
        await tester.ensureVisible(
          find.byKey(const Key('sos_countdown_cancel_button')),
        );
        await tester.tap(find.byKey(const Key('sos_countdown_cancel_button')));
        await tester.pumpAndSettle();
        expect(find.byType(ActiveSosScreen), findsNothing);

        // 2. Trigger SOS via controller -> ActiveSosScreen renders immediately.
        final outcome = await container
            .read(sosControllerProvider.notifier)
            .triggerInstantSos(source: 'app');
        expect(outcome, SosTriggerOutcome.triggered);
        await tester.pumpAndSettle();
        expect(find.byType(ActiveSosScreen), findsOneWidget);

        // 3. Tap resolve safe button -> returns to Elder Home cleanly.
        final resolveBtn = find.byKey(
          const Key('sos_active_resolve_safe_button'),
        );
        await tester.ensureVisible(resolveBtn);
        await tester.tap(resolveBtn);
        await tester.pumpAndSettle();
        expect(find.byType(ActiveSosScreen), findsNothing);
        expect(find.byKey(const Key('elder_home_confirm_button')), findsOneWidget);
      },
    );

    testWidgets(
      'renders NearbySos, Onboarding, Privacy, Account, Support, and Donations screens cleanly in Arabic RTL',
      (tester) async {
        final store = _InMemoryStore();
        final overrides = [
          secureStorageProvider.overrideWithValue(store),
          tameniApiClientProvider.overrideWithValue(
            TameniApiClient(baseUrl: ''),
          ),
          emergencyLocationServiceProvider.overrideWithValue(
            _FakeEmergencyLocation(),
          ),
          alarmFeedbackServiceProvider.overrideWithValue(_NoOpFeedback()),
        ];

        for (final screen in const <Widget>[
          NearbySosScreen(),
          OnboardingGuideScreen(),
          PrivacyPolicyScreen(),
          AccountProfileScreen(),
          SupportTicketsScreen(),
          DonationsScreen(),
        ]) {
          await tester.pumpWidget(
            ProviderScope(
              overrides: overrides,
              child: MaterialApp(
                locale: const Locale('ar'),
                theme: AppTheme.caregiverLight,
                supportedLocales: AppLocalizations.supportedLocales,
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                home: screen,
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }
      },
    );
  });
}
