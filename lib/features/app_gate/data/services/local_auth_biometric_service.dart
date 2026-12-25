import 'package:flutter/foundation.dart';
import 'package:local_auth/local_auth.dart';
import 'package:tameni/core/utils/app_logger.dart';
import 'package:tameni/features/app_gate/domain/services/biometric_auth_service.dart';

/// Biometric authenticator backed by Android BiometricPrompt & iOS Face ID/Touch ID.
class LocalAuthBiometricService implements BiometricAuthService {
  LocalAuthBiometricService({LocalAuthentication? localAuth})
      : _localAuth = localAuth ?? LocalAuthentication();

  static const String _logTag = 'LocalAuthBiometricService';
  final LocalAuthentication _localAuth;

  @override
  Future<bool> isBiometricAvailable() async {
    if (kIsWeb) return false;

    try {
      final isSupported = await _localAuth.isDeviceSupported();
      if (!isSupported) return false;
      final canCheck = await _localAuth.canCheckBiometrics;
      return canCheck || isSupported;
    } catch (error, stackTrace) {
      AppLogger.error(
        _logTag,
        'Biometric availability check failed safely',
        error: error,
        stackTrace: stackTrace,
      );
      return false;
    }
  }

  @override
  Future<bool> authenticate({required String localizedReason}) async {
    if (kIsWeb) return false;

    try {
      return await _localAuth.authenticate(
        localizedReason: localizedReason,
        options: const AuthenticationOptions(
          stickyAuth: true,
          biometricOnly: false,
        ),
      );
    } catch (error, stackTrace) {
      AppLogger.error(
        _logTag,
        'Biometric authentication failed safely',
        error: error,
        stackTrace: stackTrace,
      );
      return false;
    }
  }
}
