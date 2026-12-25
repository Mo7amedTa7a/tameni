import 'package:tameni/core/constants/api_constants.dart';
import 'package:tameni/core/network/tameni_api_client.dart';
import 'package:tameni/core/utils/app_logger.dart';
import 'package:tameni/features/app_gate/domain/entities/app_status_info.dart';
import 'package:tameni/features/app_gate/domain/services/version_comparator.dart';

/// Fetches server maintenance and minimum supported version flags safely.
class AppInfoService {
  const AppInfoService({
    required TameniApiClient apiClient,
    String currentVersion = ApiConstants.appVersion,
  })  : _apiClient = apiClient,
        _currentVersion = currentVersion;

  static const String _logTag = 'AppInfoService';
  final TameniApiClient _apiClient;
  final String _currentVersion;

  Future<AppStatusInfo> checkAppStatus() async {
    if (!_apiClient.isConfigured) {
      return const AppStatusInfo.operational();
    }

    try {
      final remote = await _apiClient.fetchAppInfo();
      if (remote == null) {
        return const AppStatusInfo.operational();
      }

      final requiresUpdate = VersionComparator.isVersionLower(
        _currentVersion,
        remote.minSupportedVersion,
      );

      return AppStatusInfo(
        isMaintenanceMode: remote.maintenanceMode,
        maintenanceMessage: remote.maintenanceMessage,
        requiresUpdate: requiresUpdate,
        minSupportedVersion: remote.minSupportedVersion,
        latestAppVersion: remote.latestAppVersion,
      );
    } catch (error, stackTrace) {
      AppLogger.error(
        _logTag,
        'App info status check failed safely (continuing offline)',
        error: error,
        stackTrace: stackTrace,
      );
      return const AppStatusInfo.operational();
    }
  }
}
