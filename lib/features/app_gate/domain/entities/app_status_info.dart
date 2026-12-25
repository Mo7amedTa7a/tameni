/// Remote service availability and minimum supported app version status.
class AppStatusInfo {
  const AppStatusInfo({
    required this.isMaintenanceMode,
    required this.maintenanceMessage,
    required this.requiresUpdate,
    required this.minSupportedVersion,
    required this.latestAppVersion,
  });

  const AppStatusInfo.operational()
      : isMaintenanceMode = false,
        maintenanceMessage = '',
        requiresUpdate = false,
        minSupportedVersion = '1.0.0',
        latestAppVersion = '1.0.0';

  final bool isMaintenanceMode;
  final String maintenanceMessage;
  final bool requiresUpdate;
  final String minSupportedVersion;
  final String latestAppVersion;
}
