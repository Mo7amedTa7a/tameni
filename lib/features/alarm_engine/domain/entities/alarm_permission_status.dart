/// Snapshot of OS permissions required for Doze-resilient exact alarms.
class AlarmPermissionStatus {
  const AlarmPermissionStatus({
    required this.notificationsGranted,
    required this.exactAlarmGranted,
    required this.batteryOptimizationIgnored,
  });

  const AlarmPermissionStatus.allGranted()
      : notificationsGranted = true,
        exactAlarmGranted = true,
        batteryOptimizationIgnored = true;

  final bool notificationsGranted;
  final bool exactAlarmGranted;
  final bool batteryOptimizationIgnored;

  bool get isAllGranted =>
      notificationsGranted && exactAlarmGranted && batteryOptimizationIgnored;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AlarmPermissionStatus &&
        other.notificationsGranted == notificationsGranted &&
        other.exactAlarmGranted == exactAlarmGranted &&
        other.batteryOptimizationIgnored == batteryOptimizationIgnored;
  }

  @override
  int get hashCode => Object.hash(
        notificationsGranted,
        exactAlarmGranted,
        batteryOptimizationIgnored,
      );
}
