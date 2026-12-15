import 'package:tameni/features/alarm_engine/domain/entities/device_heartbeat.dart';

/// JSON adapter for [DeviceHeartbeat].
class DeviceHeartbeatModel {
  const DeviceHeartbeatModel({
    required this.batteryPercent,
    required this.isOnline,
    required this.recordedAt,
  });

  factory DeviceHeartbeatModel.fromDomain(DeviceHeartbeat entity) {
    return DeviceHeartbeatModel(
      batteryPercent: entity.batteryPercent,
      isOnline: entity.isOnline,
      recordedAt: entity.recordedAt.toUtc(),
    );
  }

  factory DeviceHeartbeatModel.fromJson(Map<String, dynamic> json) {
    return DeviceHeartbeatModel(
      batteryPercent: json['batteryPercent'] as int? ?? 100,
      isOnline: json['isOnline'] as bool? ?? true,
      recordedAt: DateTime.parse(json['recordedAt'] as String).toUtc(),
    );
  }

  final int batteryPercent;
  final bool isOnline;
  final DateTime recordedAt;

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'batteryPercent': batteryPercent,
      'isOnline': isOnline,
      'recordedAt': recordedAt.toUtc().toIso8601String(),
    };
  }

  DeviceHeartbeat toDomain() {
    return DeviceHeartbeat(
      batteryPercent: batteryPercent,
      isOnline: isOnline,
      recordedAt: recordedAt,
    );
  }
}
