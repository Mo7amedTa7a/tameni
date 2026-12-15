import 'dart:convert';
import 'package:tameni/core/constants/storage_keys.dart';
import 'package:tameni/core/utils/app_logger.dart';
import 'package:tameni/core/utils/secure_storage_service.dart';
import 'package:tameni/features/alarm_engine/data/models/alarm_schedule_config_model.dart';
import 'package:tameni/features/alarm_engine/data/models/device_heartbeat_model.dart';
import 'package:tameni/features/alarm_engine/domain/entities/alarm_schedule_config.dart';
import 'package:tameni/features/alarm_engine/domain/entities/device_heartbeat.dart';

/// Encrypted local persistence for alarm schedule settings and device heartbeat.
class AlarmScheduleLocalDataSource {
  AlarmScheduleLocalDataSource({required SecureKeyValueStore secureStorage})
      : _secureStorage = secureStorage;

  static const String _logTag = 'AlarmScheduleLocal';
  final SecureKeyValueStore _secureStorage;

  Future<AlarmScheduleConfig> readScheduleOrDefault({
    required DateTime now,
  }) async {
    try {
      final raw =
          await _secureStorage.read(key: StorageKeys.alarmScheduleConfig);
      if (raw != null && raw.trim().isNotEmpty) {
        final decoded = jsonDecode(raw);
        if (decoded is Map) {
          return AlarmScheduleConfigModel.fromJson(
            Map<String, dynamic>.from(decoded),
          ).toDomain();
        }
      }
    } catch (error, stackTrace) {
      AppLogger.error(
        _logTag,
        'Failed to read alarm schedule config; falling back to default',
        error: error,
        stackTrace: stackTrace,
      );
    }

    return AlarmScheduleConfig(
      updatedAt: now.toUtc(),
      updatedByActorId: 'system_default',
    );
  }

  Future<void> writeSchedule(AlarmScheduleConfig config) async {
    try {
      final encoded =
          jsonEncode(AlarmScheduleConfigModel.fromDomain(config).toJson());
      await _secureStorage.write(
        key: StorageKeys.alarmScheduleConfig,
        value: encoded,
      );
    } catch (error, stackTrace) {
      AppLogger.error(
        _logTag,
        'Failed to persist alarm schedule config',
        error: error,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  Future<DeviceHeartbeat?> readLatestHeartbeat() async {
    try {
      final raw =
          await _secureStorage.read(key: StorageKeys.latestDeviceHeartbeat);
      if (raw == null || raw.trim().isEmpty) {
        return null;
      }
      final decoded = jsonDecode(raw);
      if (decoded is! Map) {
        return null;
      }
      return DeviceHeartbeatModel.fromJson(Map<String, dynamic>.from(decoded))
          .toDomain();
    } catch (error, stackTrace) {
      AppLogger.error(
        _logTag,
        'Failed to read latest device heartbeat',
        error: error,
        stackTrace: stackTrace,
      );
      return null;
    }
  }

  Future<void> writeLatestHeartbeat(DeviceHeartbeat heartbeat) async {
    try {
      final encoded =
          jsonEncode(DeviceHeartbeatModel.fromDomain(heartbeat).toJson());
      await _secureStorage.write(
        key: StorageKeys.latestDeviceHeartbeat,
        value: encoded,
      );
    } catch (error, stackTrace) {
      AppLogger.error(
        _logTag,
        'Failed to persist latest device heartbeat',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }
}
