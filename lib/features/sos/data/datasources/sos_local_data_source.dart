import 'dart:convert';

import 'package:tameni/core/constants/storage_keys.dart';
import 'package:tameni/core/utils/app_logger.dart';
import 'package:tameni/core/utils/secure_storage_service.dart';
import 'package:tameni/features/sos/domain/entities/active_sos_alert.dart';

/// Encrypted local storage for active SOS sessions, quota timestamps, and nearby toggles.
class SosLocalDataSource {
  const SosLocalDataSource({required SecureKeyValueStore secureStorage})
      : _secureStorage = secureStorage;

  static const String _logTag = 'SosLocalDataSource';
  final SecureKeyValueStore _secureStorage;

  Future<ActiveSosAlert?> readActiveSos() async {
    try {
      final raw = await _secureStorage.read(key: StorageKeys.activeSosAlert);
      if (raw == null || raw.isEmpty) return null;
      return ActiveSosAlert.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (error, stackTrace) {
      AppLogger.error(
        _logTag,
        'Failed to read active SOS state',
        error: error,
        stackTrace: stackTrace,
      );
      return null;
    }
  }

  Future<void> writeActiveSos(ActiveSosAlert? alert) async {
    if (alert == null) {
      await _secureStorage.delete(key: StorageKeys.activeSosAlert);
      return;
    }
    await _secureStorage.write(
      key: StorageKeys.activeSosAlert,
      value: jsonEncode(alert.toJson()),
    );
  }

  Future<List<DateTime>> readDailyTimestamps() async {
    try {
      final raw = await _secureStorage.read(
        key: StorageKeys.sosDailyTimestamps,
      );
      if (raw == null || raw.isEmpty) return const <DateTime>[];
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .whereType<String>()
          .map((item) => DateTime.parse(item).toUtc())
          .toList(growable: false);
    } catch (error, stackTrace) {
      AppLogger.error(
        _logTag,
        'Failed to read SOS quota timestamps',
        error: error,
        stackTrace: stackTrace,
      );
      return const <DateTime>[];
    }
  }

  Future<void> writeDailyTimestamps(List<DateTime> timestamps) async {
    await _secureStorage.write(
      key: StorageKeys.sosDailyTimestamps,
      value: jsonEncode(
        timestamps.map((t) => t.toUtc().toIso8601String()).toList(),
      ),
    );
  }

  Future<bool> readBroadcastEnabled() async {
    try {
      return (await _secureStorage.read(
            key: StorageKeys.sosBroadcastEnabled,
          )) ==
          'true';
    } catch (_) {
      return false;
    }
  }

  Future<void> writeBroadcastEnabled(bool enabled) async {
    await _secureStorage.write(
      key: StorageKeys.sosBroadcastEnabled,
      value: enabled ? 'true' : 'false',
    );
  }

  Future<bool> readSharePhoneEnabled() async {
    try {
      return (await _secureStorage.read(
            key: StorageKeys.sosSharePhoneEnabled,
          )) ==
          'true';
    } catch (_) {
      return false;
    }
  }

  Future<void> writeSharePhoneEnabled(bool enabled) async {
    await _secureStorage.write(
      key: StorageKeys.sosSharePhoneEnabled,
      value: enabled ? 'true' : 'false',
    );
  }
}
