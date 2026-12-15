import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:tameni/core/utils/app_logger.dart';

/// Abstraction over encrypted key-value storage so domain/data layers remain testable.
abstract interface class SecureKeyValueStore {
  Future<String?> read({required String key});
  Future<void> write({required String key, required String value});
  Future<void> delete({required String key});
  Future<bool> containsKey({required String key});
}

/// Production [SecureKeyValueStore] backed by `flutter_secure_storage`.
///
/// Uses Android KeyStore AES-GCM / RSA-OAEP ciphers (default in v11+) and
/// `first_unlock_this_device` on iOS so background alarm wakeups after first
/// device unlock can still access persisted state without backup leakage.
class FlutterSecureStorageService implements SecureKeyValueStore {
  FlutterSecureStorageService({FlutterSecureStorage? storage})
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(),
              iOptions: IOSOptions(
                accessibility: KeychainAccessibility.first_unlock_this_device,
              ),
            );

  static const String _logTag = 'SecureStorage';
  final FlutterSecureStorage _storage;

  @override
  Future<String?> read({required String key}) async {
    try {
      return await _storage.read(key: key);
    } catch (error, stackTrace) {
      AppLogger.error(
        _logTag,
        'Failed to read encrypted key "$key"',
        error: error,
        stackTrace: stackTrace,
      );
      return null;
    }
  }

  @override
  Future<void> write({required String key, required String value}) async {
    try {
      await _storage.write(key: key, value: value);
    } catch (error, stackTrace) {
      AppLogger.error(
        _logTag,
        'Failed to write encrypted key "$key"',
        error: error,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  @override
  Future<void> delete({required String key}) async {
    try {
      await _storage.delete(key: key);
    } catch (error, stackTrace) {
      AppLogger.error(
        _logTag,
        'Failed to delete encrypted key "$key"',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  @override
  Future<bool> containsKey({required String key}) async {
    try {
      return await _storage.containsKey(key: key);
    } catch (error, stackTrace) {
      AppLogger.error(
        _logTag,
        'Failed to check encrypted key "$key"',
        error: error,
        stackTrace: stackTrace,
      );
      return false;
    }
  }
}
