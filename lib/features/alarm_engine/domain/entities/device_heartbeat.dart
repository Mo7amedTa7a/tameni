import 'package:tameni/core/constants/alarm_constants.dart';

/// Lightweight periodic heartbeat capturing elder phone battery and connectivity.
class DeviceHeartbeat {
  const DeviceHeartbeat({
    required this.batteryPercent,
    required this.isOnline,
    required this.recordedAt,
  });

  final int batteryPercent;
  final bool isOnline;
  final DateTime recordedAt;

  /// Whether caregivers should be warned about low elder phone battery (`< 15%`).
  bool get isLowBattery =>
      batteryPercent >= 0 &&
      batteryPercent < AlarmConstants.lowBatteryThresholdPercent;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is DeviceHeartbeat &&
        other.batteryPercent == batteryPercent &&
        other.isOnline == isOnline &&
        other.recordedAt == recordedAt;
  }

  @override
  int get hashCode => Object.hash(batteryPercent, isOnline, recordedAt);
}
