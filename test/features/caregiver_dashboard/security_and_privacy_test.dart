import 'package:flutter_test/flutter_test.dart';
import 'package:tameni/core/utils/secure_storage_service.dart';
import 'package:tameni/features/alarm_engine/data/datasources/alarm_schedule_local_data_source.dart';
import 'package:tameni/features/alarm_engine/domain/entities/alarm_schedule_config.dart';
import 'package:tameni/features/alarm_engine/domain/entities/device_heartbeat.dart';
import 'package:tameni/features/alarm_engine/domain/entities/escalation_stage.dart';
import 'package:tameni/features/caregiver_dashboard/data/datasources/caregiver_local_data_source.dart';
import 'package:tameni/features/caregiver_dashboard/data/repositories/caregiver_repository_impl.dart';
import 'package:tameni/features/caregiver_dashboard/domain/services/emergency_alert_rate_limiter.dart';
import 'package:tameni/features/caregiver_dashboard/domain/services/privacy_location_guard.dart';
import 'package:tameni/features/pairing/domain/entities/paired_session.dart';
import 'package:tameni/features/pairing/domain/exceptions/pairing_exception.dart';

class _InMemorySecureStore implements SecureKeyValueStore {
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

void main() {
  late _InMemorySecureStore store;
  late CaregiverRepositoryImpl repository;
  final verifiedSession = PairedSession(
    sessionId: 'sess-1',
    caregiverId: 'cg-ahmed-1',
    caregiverName: 'أحمد',
    pairedAt: DateTime.utc(2026, 12, 15, 8, 0),
    isVerified: true,
  );

  setUp(() {
    store = _InMemorySecureStore();
    repository = CaregiverRepositoryImpl(
      caregiverLocalDataSource: CaregiverLocalDataSource(secureStorage: store),
      scheduleLocalDataSource:
          AlarmScheduleLocalDataSource(secureStorage: store),
    );
  });

  group('CaregiverRepositoryImpl RBAC, E.164, Audit & Rate Limiting', () {
    test('rejects unauthorized mutations when session is null', () async {
      final now = DateTime.utc(2026, 12, 15, 9, 0);
      await expectLater(
        repository.updateScheduleWithAudit(
          session: null,
          schedule: AlarmScheduleConfig(
            hour: 10,
            minute: 30,
            updatedAt: now,
            updatedByActorId: 'x',
          ),
          now: now,
        ),
        throwsA(isA<UnauthorizedCaregiverActionException>()),
      );

      await expectLater(
        repository.addEmergencyContact(
          session: null,
          name: 'عمر',
          relationship: 'الابن',
          rawPhone: '+201012345678',
          now: now,
        ),
        throwsA(isA<UnauthorizedCaregiverActionException>()),
      );
    });

    test('enforces E.164 validation and logs masked phones with actorId', () async {
      final now = DateTime.utc(2026, 12, 15, 9, 0);

      await expectLater(
        repository.addEmergencyContact(
          session: verifiedSession,
          name: 'عمر',
          relationship: 'الابن',
          rawPhone: '01012345678',
          now: now,
        ),
        throwsA(isA<FormatException>()),
      );

      final contact = await repository.addEmergencyContact(
        session: verifiedSession,
        name: 'عمر',
        relationship: 'الابن',
        rawPhone: '0020 101-234-5678',
        now: now,
      );
      expect(contact.e164Phone, '+201012345678');
      expect(contact.maskedPhone, '+20******5678');

      final logs = await repository.loadAuditLogs(session: verifiedSession);
      expect(logs.length, 1);
      expect(logs.first.actorId, verifiedSession.caregiverId);
      expect(logs.first.action, 'EMERGENCY_CONTACT_ADDED');
      expect(logs.first.summary, contains('+20******5678'));
      expect(logs.first.summary, isNot(contains('+201012345678')));
    });

    test('rate-limits emergency alerts within 5-minute cooldown', () async {
      final t0 = DateTime.utc(2026, 12, 15, 10, 0);
      expect(
        await repository.tryTriggerRateLimitedEmergencyAlert(
          cycleId: 'cycle-1',
          now: t0,
        ),
        isTrue,
      );
      expect(
        await repository.tryTriggerRateLimitedEmergencyAlert(
          cycleId: 'cycle-1',
          now: t0.add(const Duration(minutes: 2)),
        ),
        isFalse,
      );
      expect(
        await repository.tryTriggerRateLimitedEmergencyAlert(
          cycleId: 'cycle-1',
          now: t0.add(const Duration(minutes: 5)),
        ),
        isTrue,
      );

      const limiter = EmergencyAlertRateLimiter();
      expect(limiter.canTriggerAlert(lastAlertAt: null, now: t0), isTrue);
    });
  });

  group('PrivacyLocationGuard & DeviceHeartbeat', () {
    test('allows location ONLY during active escalation with explicit consent', () {
      expect(
        PrivacyLocationGuard.canTransmitLocation(
          currentStage: EscalationStage.idle,
          hasExplicitConsent: true,
        ),
        isFalse,
      );
      expect(
        PrivacyLocationGuard.canTransmitLocation(
          currentStage: EscalationStage.stage1Gentle,
          hasExplicitConsent: true,
        ),
        isFalse,
      );
      expect(
        PrivacyLocationGuard.canTransmitLocation(
          currentStage: EscalationStage.acknowledged,
          hasExplicitConsent: true,
        ),
        isFalse,
      );
      expect(
        PrivacyLocationGuard.canTransmitLocation(
          currentStage: EscalationStage.stage3Urgent,
          hasExplicitConsent: false,
        ),
        isFalse,
      );
      expect(
        PrivacyLocationGuard.canTransmitLocation(
          currentStage: EscalationStage.stage2Reminder,
          hasExplicitConsent: true,
        ),
        isTrue,
      );
      expect(
        PrivacyLocationGuard.canTransmitLocation(
          currentStage: EscalationStage.escalatedEmergency,
          hasExplicitConsent: true,
        ),
        isTrue,
      );
    });

    test('flags low battery strictly below 15%', () {
      final low = DeviceHeartbeat(
        batteryPercent: 14,
        isOnline: true,
        recordedAt: DateTime.utc(2026, 12, 15),
      );
      final ok = DeviceHeartbeat(
        batteryPercent: 15,
        isOnline: true,
        recordedAt: DateTime.utc(2026, 12, 15),
      );
      expect(low.isLowBattery, isTrue);
      expect(ok.isLowBattery, isFalse);
    });
  });
}
