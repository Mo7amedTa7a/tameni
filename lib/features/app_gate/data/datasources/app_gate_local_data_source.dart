import 'package:tameni/core/constants/storage_keys.dart';
import 'package:tameni/core/utils/app_logger.dart';
import 'package:tameni/core/utils/secure_storage_service.dart';

/// Encrypted local persistence for AppGate security preferences.
class AppGateLocalDataSource {
  const AppGateLocalDataSource({required SecureKeyValueStore secureStorage})
      : _secureStorage = secureStorage;

  static const String _logTag = 'AppGateLocalDataSource';
  final SecureKeyValueStore _secureStorage;

  Future<bool> readBiometricLockEnabled() async {
    try {
      final raw = await _secureStorage.read(
        key: StorageKeys.biometricLockEnabled,
      );
      return raw == 'true';
    } catch (error, stackTrace) {
      AppLogger.error(
        _logTag,
        'Failed to read biometric lock preference',
        error: error,
        stackTrace: stackTrace,
      );
      return false;
    }
  }

  Future<void> writeBiometricLockEnabled(bool enabled) async {
    await _secureStorage.write(
      key: StorageKeys.biometricLockEnabled,
      value: enabled ? 'true' : 'false',
    );
  }
}
