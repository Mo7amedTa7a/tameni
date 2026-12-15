import 'dart:convert';
import 'package:tameni/core/constants/storage_keys.dart';
import 'package:tameni/core/utils/app_logger.dart';
import 'package:tameni/core/utils/secure_storage_service.dart';
import 'package:tameni/features/pairing/data/models/paired_session_model.dart';
import 'package:tameni/features/pairing/data/models/pairing_token_model.dart';
import 'package:tameni/features/pairing/domain/entities/app_mode.dart';

/// Encrypted local storage for pairing tokens, verified sessions, and app mode.
class PairingLocalDataSource {
  PairingLocalDataSource({required SecureKeyValueStore secureStorage})
      : _secureStorage = secureStorage;

  static const String _logTag = 'PairingLocalData';
  final SecureKeyValueStore _secureStorage;

  Future<AppMode> readAppMode() async {
    try {
      final raw = await _secureStorage.read(key: StorageKeys.activeAppMode);
      return AppMode.fromCode(raw);
    } catch (error, stackTrace) {
      AppLogger.error(
        _logTag,
        'Failed to read active app mode',
        error: error,
        stackTrace: stackTrace,
      );
      return AppMode.elder;
    }
  }

  Future<void> writeAppMode(AppMode mode) async {
    await _secureStorage.write(key: StorageKeys.activeAppMode, value: mode.code);
  }

  Future<PairingTokenModel?> readActiveToken() async {
    try {
      final raw =
          await _secureStorage.read(key: StorageKeys.activePairingToken);
      if (raw == null || raw.trim().isEmpty) return null;
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      return PairingTokenModel.fromJson(Map<String, dynamic>.from(decoded));
    } catch (error, stackTrace) {
      AppLogger.error(
        _logTag,
        'Failed to read pairing token',
        error: error,
        stackTrace: stackTrace,
      );
      return null;
    }
  }

  Future<void> writeActiveToken(PairingTokenModel token) async {
    await _secureStorage.write(
      key: StorageKeys.activePairingToken,
      value: jsonEncode(token.toJson()),
    );
  }

  Future<PairedSessionModel?> readPairedSession() async {
    try {
      final raw = await _secureStorage.read(key: StorageKeys.pairingSession);
      if (raw == null || raw.trim().isEmpty) return null;
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      return PairedSessionModel.fromJson(Map<String, dynamic>.from(decoded));
    } catch (error, stackTrace) {
      AppLogger.error(
        _logTag,
        'Failed to read paired session',
        error: error,
        stackTrace: stackTrace,
      );
      return null;
    }
  }

  Future<void> writePairedSession(PairedSessionModel session) async {
    await _secureStorage.write(
      key: StorageKeys.pairingSession,
      value: jsonEncode(session.toJson()),
    );
  }

  Future<void> deletePairedSession() async {
    await _secureStorage.delete(key: StorageKeys.pairingSession);
  }
}
