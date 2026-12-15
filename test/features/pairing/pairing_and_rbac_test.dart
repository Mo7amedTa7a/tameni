import 'package:flutter_test/flutter_test.dart';
import 'package:tameni/core/constants/alarm_constants.dart';
import 'package:tameni/core/utils/secure_storage_service.dart';
import 'package:tameni/features/pairing/data/datasources/pairing_local_data_source.dart';
import 'package:tameni/features/pairing/data/repositories/pairing_repository_impl.dart';
import 'package:tameni/features/pairing/domain/exceptions/pairing_exception.dart';
import 'package:tameni/features/pairing/domain/services/pairing_rbac_guard.dart';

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
  late PairingRepositoryImpl repository;

  setUp(() {
    store = _InMemorySecureStore();
    repository = PairingRepositoryImpl(
      localDataSource: PairingLocalDataSource(secureStorage: store),
    );
  });

  group('PairingRepositoryImpl & RBAC', () {
    test('generates 6-digit OTP expiring in 10 minutes and verifies once', () async {
      final t0 = DateTime.utc(2026, 12, 15, 10, 0);
      final token = await repository.generatePairingToken(now: t0);

      expect(token.otpCode.length, AlarmConstants.pairingOtpLength);
      expect(int.tryParse(token.otpCode), isNotNull);
      expect(token.expiresAt, t0.add(const Duration(minutes: 10)));
      expect(token.qrPayload, contains(token.otpCode));
      expect(token.isUsed, isFalse);

      // Invalid OTP rejected
      await expectLater(
        repository.verifyAndConsumeOtp(
          otpCode: '000000' == token.otpCode ? '111111' : '000000',
          caregiverName: 'أحمد',
          now: t0.add(const Duration(minutes: 1)),
        ),
        throwsA(isA<PairingCodeInvalidException>()),
      );

      // Valid OTP succeeds within 10 minutes
      final session = await repository.verifyAndConsumeOtp(
        otpCode: token.otpCode,
        caregiverName: 'أحمد',
        now: t0.add(const Duration(minutes: 5)),
      );
      expect(session.isVerified, isTrue);
      expect(session.caregiverName, 'أحمد');
      expect(PairingRbacGuard.requireVerifiedCaregiver(session), session);

      // Single-use replay rejected
      await expectLater(
        repository.verifyAndConsumeOtp(
          otpCode: token.otpCode,
          caregiverName: 'أحمد',
          now: t0.add(const Duration(minutes: 6)),
        ),
        throwsA(isA<PairingCodeAlreadyUsedException>()),
      );
    });

    test('rejects expired OTP after 10 minutes', () async {
      final t0 = DateTime.utc(2026, 12, 15, 10, 0);
      final token = await repository.generatePairingToken(now: t0);

      await expectLater(
        repository.verifyAndConsumeOtp(
          otpCode: token.otpCode,
          caregiverName: 'سارة',
          now: t0.add(const Duration(minutes: 10)),
        ),
        throwsA(isA<PairingCodeExpiredException>()),
      );
    });

    test('PairingRbacGuard blocks unverified or null caregiver sessions', () {
      expect(
        () => PairingRbacGuard.requireVerifiedCaregiver(null),
        throwsA(isA<UnauthorizedCaregiverActionException>()),
      );
    });
  });
}
