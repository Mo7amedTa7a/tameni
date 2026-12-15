import 'dart:math';

import 'package:tameni/core/constants/alarm_constants.dart';
import 'package:tameni/features/pairing/data/datasources/pairing_local_data_source.dart';
import 'package:tameni/features/pairing/data/models/paired_session_model.dart';
import 'package:tameni/features/pairing/data/models/pairing_token_model.dart';
import 'package:tameni/features/pairing/domain/entities/app_mode.dart';
import 'package:tameni/features/pairing/domain/entities/paired_session.dart';
import 'package:tameni/features/pairing/domain/entities/pairing_token.dart';
import 'package:tameni/features/pairing/domain/exceptions/pairing_exception.dart';
import 'package:tameni/features/pairing/domain/repositories/pairing_repository.dart';

/// Cryptographic single-use 10-minute OTP/QR pairing repository.
class PairingRepositoryImpl implements PairingRepository {
  PairingRepositoryImpl({
    required PairingLocalDataSource localDataSource,
    Random? secureRandom,
  })  : _localDataSource = localDataSource,
        _random = secureRandom ?? Random.secure();

  final PairingLocalDataSource _localDataSource;
  final Random _random;

  @override
  Future<AppMode> loadAppMode() => _localDataSource.readAppMode();

  @override
  Future<void> saveAppMode(AppMode mode) => _localDataSource.writeAppMode(mode);

  @override
  Future<PairingToken?> loadActiveToken() async {
    final model = await _localDataSource.readActiveToken();
    return model?.toDomain();
  }

  @override
  Future<PairingToken> generatePairingToken({required DateTime now}) async {
    final createdAt = now.toUtc();
    final expiresAt = createdAt.add(AlarmConstants.pairingCodeExpiry);
    final otp = List<int>.generate(
      AlarmConstants.pairingOtpLength,
      (_) => _random.nextInt(10),
    ).join();

    final token = PairingToken(
      otpCode: otp,
      qrPayload: 'tameni://pair?code=$otp&exp=${expiresAt.toIso8601String()}',
      createdAt: createdAt,
      expiresAt: expiresAt,
      isUsed: false,
    );

    await _localDataSource.writeActiveToken(
      PairingTokenModel.fromDomain(token),
    );
    return token;
  }

  @override
  Future<PairedSession> verifyAndConsumeOtp({
    required String otpCode,
    required String caregiverName,
    required DateTime now,
  }) async {
    final trimmedOtp = otpCode.trim();
    final trimmedName = caregiverName.trim();
    if (trimmedOtp.length != AlarmConstants.pairingOtpLength) {
      throw const PairingCodeInvalidException();
    }
    if (trimmedName.isEmpty) {
      throw const PairingCodeInvalidException('Caregiver name is required');
    }

    final tokenModel = await _localDataSource.readActiveToken();
    if (tokenModel == null) {
      throw const PairingCodeInvalidException();
    }
    final token = tokenModel.toDomain();

    if (token.isUsed) {
      throw const PairingCodeAlreadyUsedException();
    }
    if (token.isExpiredAt(now)) {
      throw const PairingCodeExpiredException();
    }
    if (!_constantTimeEquals(token.otpCode, trimmedOtp)) {
      throw const PairingCodeInvalidException();
    }

    // Consume token immediately to strictly enforce single-use OTP.
    await _localDataSource.writeActiveToken(
      PairingTokenModel.fromDomain(token.markUsed()),
    );

    final utcNow = now.toUtc();
    final session = PairedSession(
      sessionId: 'sess_${utcNow.millisecondsSinceEpoch}_${_randomHex(8)}',
      caregiverId: 'cg_${_randomHex(12)}',
      caregiverName: trimmedName,
      pairedAt: utcNow,
      isVerified: true,
    );

    await _localDataSource.writePairedSession(
      PairedSessionModel.fromDomain(session),
    );
    return session;
  }

  @override
  Future<PairedSession?> loadPairedSession() async {
    final model = await _localDataSource.readPairedSession();
    return model?.toDomain();
  }

  @override
  Future<void> unpairSession() => _localDataSource.deletePairedSession();

  bool _constantTimeEquals(String a, String b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return diff == 0;
  }

  String _randomHex(int length) {
    const chars = '0123456789abcdef';
    return List<String>.generate(
      length,
      (_) => chars[_random.nextInt(chars.length)],
    ).join();
  }
}
