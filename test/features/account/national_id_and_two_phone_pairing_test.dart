import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:tameni/app.dart';
import 'package:tameni/core/constants/storage_keys.dart';
import 'package:tameni/core/network/tameni_api_client.dart';
import 'package:tameni/core/theme/app_theme.dart';
import 'package:tameni/core/utils/core_providers.dart';
import 'package:tameni/core/utils/egyptian_national_id_validator.dart';
import 'package:tameni/core/utils/secure_storage_service.dart';
import 'package:tameni/features/account/presentation/providers/account_providers.dart';
import 'package:tameni/features/account/presentation/screens/national_id_auth_screen.dart';
import 'package:tameni/features/alarm_engine/domain/entities/alarm_permission_status.dart';
import 'package:tameni/features/alarm_engine/domain/entities/check_in_cycle.dart';
import 'package:tameni/features/alarm_engine/domain/entities/escalation_policy.dart';
import 'package:tameni/features/alarm_engine/domain/entities/escalation_stage.dart';
import 'package:tameni/features/alarm_engine/domain/services/alarm_feedback_service.dart';
import 'package:tameni/features/alarm_engine/domain/services/exact_alarm_scheduler.dart';
import 'package:tameni/features/alarm_engine/presentation/providers/alarm_engine_providers.dart';
import 'package:tameni/features/app_gate/presentation/providers/app_gate_providers.dart';
import 'package:tameni/features/app_gate/presentation/screens/blocked_screen.dart';
import 'package:tameni/features/caregiver_dashboard/domain/services/push_notification_service.dart';
import 'package:tameni/features/caregiver_dashboard/presentation/providers/caregiver_providers.dart';
import 'package:tameni/features/pairing/domain/entities/app_mode.dart';
import 'package:tameni/features/pairing/presentation/providers/pairing_providers.dart';
import 'package:tameni/l10n/app_localizations.dart';

class _InMemoryStore implements SecureKeyValueStore {
  final Map<String, String> backing = <String, String>{};

  @override
  Future<bool> containsKey({required String key}) async =>
      backing.containsKey(key);

  @override
  Future<void> delete({required String key}) async => backing.remove(key);

  @override
  Future<String?> read({required String key}) async => backing[key];

  @override
  Future<void> write({required String key, required String value}) async {
    backing[key] = value;
  }
}

class _NoOpScheduler implements ExactAlarmScheduler {
  @override
  Future<void> initialize() async {}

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

  @override
  Future<void> cancelCycleAlarms() async {}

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

class _NoOpPushService implements PushNotificationService {
  @override
  bool get isInitialized => false;

  @override
  Future<bool> initialize() async => false;

  @override
  Future<String?> getDeviceToken() async => null;
}

void main() {
  group('EgyptianNationalIdValidator', () {
    final refNow = DateTime.utc(2026, 12, 25);

    test('validates 1900s Egyptian National ID and derives age, gender, masked', () {
      final res = EgyptianNationalIdValidator.validate(
        '28506150101234',
        now: refNow,
      );
      expect(res.isValid, isTrue);
      expect(res.normalized, '28506150101234');
      expect(res.masked, '**********1234');
      expect(res.governorateCode, '01');
      expect(res.gender, 'male');
      expect(res.age, 41);
    });

    test('normalizes Arabic-Indic digits and extracts female gender', () {
      final res = EgyptianNationalIdValidator.validate(
        '٣٠٢٠٣٠٤٢١٠١٢٢٩',
        now: refNow,
      );
      expect(res.isValid, isTrue);
      expect(res.normalized, '30203042101229');
      expect(res.masked, '**********1229');
      expect(res.governorateCode, '21');
      expect(res.gender, 'female');
      expect(res.age, 24);
    });

    test('rejects invalid governorate, impossible dates, and bad lengths', () {
      expect(
        EgyptianNationalIdValidator.validate('28506159901234', now: refNow)
            .isValid,
        isFalse,
      );
      expect(
        EgyptianNationalIdValidator.validate('28502300101234', now: refNow)
            .isValid,
        isFalse,
      );
      expect(
        EgyptianNationalIdValidator.validate('12345', now: refNow).isValid,
        isFalse,
      );
    });
  });

  group('Two-phone pairing + remote live Caregiver Dashboard sync', () {
    test(
      'Phone B pairs with ZERO local elderId using Arabic OTP digits and pulls Phone A live dashboard',
      () async {
        final phoneBStore = _InMemoryStore();
        final fixedNow = DateTime.utc(2026, 12, 25, 14, 0);
        String? receivedVerifyBody;

        final mockHttp = MockClient((request) async {
          if (request.url.path.endsWith('/pairing/verify')) {
            receivedVerifyBody = request.body;
            return http.Response.bytes(
              utf8.encode(
                jsonEncode(<String, dynamic>{
                  'caregiverId': 'cg_phone_b_01',
                  'elderId': 'elder_phone_a_99',
                  'elderDeviceName': 'الحاج محمود',
                  'elderNationalIdMasked': '**********1234',
                  'caregiverName': 'أحمد',
                  'isVerified': true,
                  'token': 'jwt_caregiver_phone_b',
                }),
              ),
              200,
              headers: <String, String>{'content-type': 'application/json'},
            );
          }

          if (request.url.path.endsWith('/elders/elder_phone_a_99/dashboard')) {
            return http.Response.bytes(
              utf8.encode(
                jsonEncode(<String, dynamic>{
                  'elderId': 'elder_phone_a_99',
                  'deviceName': 'الحاج محمود',
                  'nationalIdMasked': '**********1234',
                  'locationConsentEnabled': true,
                  'latestHeartbeat': <String, dynamic>{
                    'batteryPercent': 11,
                    'isOnline': true,
                    'recordedAt': fixedNow.toIso8601String(),
                  },
                  'schedule': <String, dynamic>{
                    'hour': 8,
                    'minute': 30,
                    'slots': <Map<String, int>>[
                      <String, int>{'hour': 8, 'minute': 30},
                      <String, int>{'hour': 20, 'minute': 30},
                    ],
                    'isEnabled': true,
                    'stage1Minutes': 30,
                    'stage2Minutes': 15,
                    'stage3Minutes': 15,
                    'reminderStyle': 'full_screen_call',
                    'stage2AfterMinutes': 2880,
                    'updatedAt': fixedNow.toIso8601String(),
                    'updatedByActorId': 'cg_phone_b_01',
                  },
                  'activeSos': <String, dynamic>{
                    'sosId': 'sos_live_1',
                    'startedAt': fixedNow.toIso8601String(),
                  },
                  'recentCycles': <Map<String, dynamic>>[
                    <String, dynamic>{
                      'cycleId': 'cycle-2026-12-25-0830',
                      'currentStage': 'ACKNOWLEDGED',
                      'acknowledgedAt': fixedNow.toIso8601String(),
                    },
                  ],
                  'auditLogs': <Map<String, dynamic>>[
                    <String, dynamic>{
                      '_id': 'a1',
                      'action': 'CAREGIVER_PAIRED',
                      'actorId': 'cg_phone_b_01',
                      'summary': 'Caregiver paired remotely.',
                      'timestamp': fixedNow.toIso8601String(),
                    },
                  ],
                  'emergencyContacts': <Map<String, dynamic>>[
                    <String, dynamic>{
                      'id': 'c1',
                      'name': 'د. طارق',
                      'relationship': 'طبيب',
                      'maskedPhone': '+20******7788',
                      'updatedAt': fixedNow.toIso8601String(),
                      'updatedByActorId': 'cg_phone_b_01',
                    },
                  ],
                }),
              ),
              200,
              headers: <String, String>{'content-type': 'application/json'},
            );
          }

          return http.Response('{}', 404);
        });

        final container = ProviderContainer(
          overrides: [
            secureStorageProvider.overrideWithValue(phoneBStore),
            clockProvider.overrideWithValue(() => fixedNow),
            exactAlarmSchedulerProvider.overrideWithValue(_NoOpScheduler()),
            alarmFeedbackServiceProvider.overrideWithValue(_NoOpFeedback()),
            pushNotificationServiceProvider.overrideWithValue(_NoOpPushService()),
            tameniApiClientProvider.overrideWithValue(
              TameniApiClient(
                baseUrl: 'https://tameni-theta.vercel.app/api/v1',
                httpClient: mockHttp,
              ),
            ),
          ],
        );
        addTearDown(container.dispose);

        // Phone B has NO local elderDeviceId at all.
        expect(phoneBStore.backing[StorageKeys.elderDeviceId], isNull);

        // Caregiver types Arabic digits OTP '٦٥٤٣٢١' + name only.
        final session = await container
            .read(pairingControllerProvider.notifier)
            .verifyOtp(otpCode: '٦٥٤٣٢١', caregiverName: 'أحمد');

        expect(session.isVerified, isTrue);
        expect(session.caregiverName, 'أحمد');
        expect(receivedVerifyBody, contains('"otpCode":"654321"'));
        expect(receivedVerifyBody, isNot(contains('elderId')));
        expect(
          phoneBStore.backing[StorageKeys.pairedElderId],
          'elder_phone_a_99',
        );
        expect(
          phoneBStore.backing[StorageKeys.pairedElderName],
          'الحاج محمود',
        );
        expect(
          phoneBStore.backing[StorageKeys.caregiverAuthToken],
          'jwt_caregiver_phone_b',
        );

        // Caregiver Dashboard immediately pulls Phone A's remote live snapshot.
        final dash = await container.read(caregiverDashboardProvider.future);
        expect(dash.isAuthorized, isTrue);
        expect(dash.isMonitoringRemoteElder, isTrue);
        expect(dash.locationConsent, isTrue);
        expect(dash.remoteSnapshot, isNotNull);
        expect(dash.remoteSnapshot!.deviceName, 'الحاج محمود');
        expect(dash.remoteSnapshot!.nationalIdMasked, '**********1234');
        expect(dash.remoteSnapshot!.heartbeat?.batteryPercent, 11);
        expect(dash.remoteSnapshot!.heartbeat?.isLowBattery, isTrue);
        expect(dash.remoteSnapshot!.currentStage, EscalationStage.acknowledged);
        expect(dash.remoteSnapshot!.hasActiveSos, isTrue);
        expect(dash.remoteSnapshot!.schedule?.slots.length, 2);
        expect(dash.contacts.length, 1);
        expect(dash.contacts.first.name, 'د. طارق');
      },
    );
  });

  group('National ID Registration, BlockedScreen & UI', () {
    testWidgets(
      'NationalIdAuthScreen validates live Egyptian ID and BlockedScreen appears on 403 ACCOUNT_BLOCKED',
      (tester) async {
        final store = _InMemoryStore();
        final fixedNow = DateTime.utc(2026, 12, 25, 10, 0);

        final mockHttp = MockClient((request) async {
          if (request.url.path.endsWith('/auth/register-national-id')) {
            return http.Response.bytes(
              utf8.encode(
                jsonEncode(<String, dynamic>{
                  'elderId': 'elder_nid_100',
                  'deviceName': 'الحاجة فاطمة',
                  'nationalIdMasked': '**********1224',
                  'token': 'jwt_elder_nid_100',
                  'profile': <String, dynamic>{
                    'fullName': 'الحاجة فاطمة',
                    'age': 66,
                    'gender': 'female',
                  },
                  'isBlocked': false,
                }),
              ),
              201,
              headers: <String, String>{'content-type': 'application/json'},
            );
          }
          if (request.url.path.endsWith('/auth/login-national-id')) {
            return http.Response.bytes(
              utf8.encode(
                jsonEncode(<String, dynamic>{
                  'error': 'ACCOUNT_BLOCKED',
                  'message': 'موقوف لحماية الحساب',
                }),
              ),
              403,
              headers: <String, String>{'content-type': 'application/json'},
            );
          }
          if (request.url.path.endsWith('/ping')) {
            return http.Response(
              jsonEncode(<String, dynamic>{
                'serverTimeUtc': fixedNow.toIso8601String(),
              }),
              200,
            );
          }
          if (request.url.path.endsWith('/app-info')) {
            return http.Response(
              jsonEncode(<String, dynamic>{
                'maintenanceMode': false,
                'minSupportedVersion': '1.0.0',
                'latestAppVersion': '1.0.0',
                'serverTimeUtc': fixedNow.toIso8601String(),
              }),
              200,
            );
          }
          return http.Response('{}', 200);
        });

        final container = ProviderContainer(
          overrides: [
            secureStorageProvider.overrideWithValue(store),
            clockProvider.overrideWithValue(() => fixedNow),
            exactAlarmSchedulerProvider.overrideWithValue(_NoOpScheduler()),
            alarmFeedbackServiceProvider.overrideWithValue(_NoOpFeedback()),
            pushNotificationServiceProvider.overrideWithValue(_NoOpPushService()),
            tameniApiClientProvider.overrideWithValue(
              TameniApiClient(
                baseUrl: 'https://tameni-theta.vercel.app/api/v1',
                httpClient: mockHttp,
              ),
            ),
          ],
        );
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              locale: const Locale('ar'),
              theme: AppTheme.caregiverLight,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: const NationalIdAuthScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('nid_full_name_field')),
          'الحاجة فاطمة',
        );
        await tester.enterText(
          find.byKey(const Key('nid_input_field')),
          '26005120101224',
        );
        await tester.pumpAndSettle();

        // Live preview shows masked ID and derived age/gender.
        expect(find.text('**********1224'), findsOneWidget);

        await tester.enterText(find.byKey(const Key('nid_pin_field')), '4321');
        final submitBtn = find.byKey(const Key('nid_submit_button'));
        await tester.ensureVisible(submitBtn);
        await tester.tap(submitBtn);
        await tester.pumpAndSettle();

        // Masked National ID saved, raw 14-digit ID NEVER stored in secure storage.
        expect(store.backing[StorageKeys.nationalIdMasked], '**********1224');
        expect(store.backing.values.join(','), isNot(contains('26005120101224')));

        // Simulate blocked account login -> AppGateWrapper renders BlockedScreen.
        final loginOutcome = await container
            .read(accountControllerProvider.notifier)
            .loginWithNationalId(nationalId: '26005120101224', pin: '4321');
        expect(loginOutcome, NationalIdAuthOutcome.accountBlocked);
        expect(
          container.read(appGateProvider).valueOrNull?.isAccountBlocked,
          isTrue,
        );

        await container
            .read(pairingControllerProvider.notifier)
            .switchMode(AppMode.elder);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const TameniApp(),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(BlockedScreen), findsOneWidget);
        expect(find.text('موقوف لحماية الحساب'), findsOneWidget);
      },
    );
  });
}
