import 'package:battery_plus/battery_plus.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:tameni/core/utils/app_logger.dart';
import 'package:tameni/features/alarm_engine/data/datasources/alarm_schedule_local_data_source.dart';
import 'package:tameni/features/alarm_engine/domain/entities/device_heartbeat.dart';

/// Captures battery level and network connectivity for caregiver monitoring.
class DeviceHeartbeatService {
  DeviceHeartbeatService({
    required AlarmScheduleLocalDataSource localDataSource,
    Battery? battery,
    Connectivity? connectivity,
  })  : _localDataSource = localDataSource,
        _battery = battery ?? Battery(),
        _connectivity = connectivity ?? Connectivity();

  static const String _logTag = 'DeviceHeartbeat';
  final AlarmScheduleLocalDataSource _localDataSource;
  final Battery _battery;
  final Connectivity _connectivity;

  Future<DeviceHeartbeat> captureHeartbeat({DateTime? now}) async {
    final timestamp = (now ?? DateTime.now()).toUtc();
    var batteryLevel = 100;
    var isOnline = true;

    try {
      batteryLevel = await _battery.batteryLevel;
    } catch (error, stackTrace) {
      AppLogger.error(
        _logTag,
        'Failed to query device battery level',
        error: error,
        stackTrace: stackTrace,
      );
    }

    try {
      final results = await _connectivity.checkConnectivity();
      isOnline = results.any((item) => item != ConnectivityResult.none);
    } catch (error, stackTrace) {
      AppLogger.error(
        _logTag,
        'Failed to query network connectivity',
        error: error,
        stackTrace: stackTrace,
      );
    }

    final heartbeat = DeviceHeartbeat(
      batteryPercent: batteryLevel.clamp(0, 100),
      isOnline: isOnline,
      recordedAt: timestamp,
    );
    await _localDataSource.writeLatestHeartbeat(heartbeat);
    return heartbeat;
  }

  Future<DeviceHeartbeat?> loadLastKnownHeartbeat() {
    return _localDataSource.readLatestHeartbeat();
  }
}
