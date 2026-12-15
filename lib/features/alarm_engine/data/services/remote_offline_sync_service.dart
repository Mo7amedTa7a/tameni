import 'package:tameni/core/constants/storage_keys.dart';
import 'package:tameni/core/network/tameni_api_client.dart';
import 'package:tameni/core/utils/app_logger.dart';
import 'package:tameni/core/utils/secure_storage_service.dart';
import 'package:tameni/features/alarm_engine/data/datasources/check_in_local_data_source.dart';
import 'package:tameni/features/alarm_engine/data/models/device_heartbeat_model.dart';
import 'package:tameni/features/alarm_engine/domain/entities/device_heartbeat.dart';
import 'package:tameni/features/alarm_engine/domain/repositories/check_in_state_repository.dart';
import 'package:tameni/features/alarm_engine/domain/services/offline_sync_service.dart';

/// Offline-first sync worker uploading queued cycles and heartbeat via HTTPS.
class RemoteOfflineSyncService implements OfflineSyncService {
  RemoteOfflineSyncService({
    required TameniApiClient apiClient,
    required CheckInLocalDataSource localDataSource,
    required CheckInStateRepository checkInRepository,
    required SecureKeyValueStore secureStorage,
    String deviceName = 'Tameni Elder Device',
  })  : _apiClient = apiClient,
        _localDataSource = localDataSource,
        _checkInRepository = checkInRepository,
        _secureStorage = secureStorage,
        _deviceName = deviceName;

  static const String _logTag = 'RemoteOfflineSync';
  final TameniApiClient _apiClient;
  final CheckInLocalDataSource _localDataSource;
  final CheckInStateRepository _checkInRepository;
  final SecureKeyValueStore _secureStorage;
  final String _deviceName;

  @override
  Future<SyncSummary> syncPendingData({DeviceHeartbeat? heartbeat}) async {
    final pendingModels = await _localDataSource.readPendingSyncQueue();
    if (!_apiClient.isConfigured) {
      return SyncSummary(
        syncedCyclesCount: 0,
        remainingPendingCount: pendingModels.length,
        isConfigured: false,
        succeeded: false,
      );
    }

    try {
      final credentials = await _ensureElderCredentials();
      if (credentials == null) {
        return SyncSummary(
          syncedCyclesCount: 0,
          remainingPendingCount: pendingModels.length,
          isConfigured: true,
          succeeded: false,
        );
      }

      var syncedCount = 0;
      if (pendingModels.isNotEmpty) {
        final syncedIds = await _apiClient.syncCheckInCycles(
          elderId: credentials.elderId,
          authToken: credentials.token,
          cycles: pendingModels,
        );
        for (final cycleId in syncedIds) {
          await _checkInRepository.markCycleSynced(cycleId);
          syncedCount++;
        }
      }

      if (heartbeat != null) {
        await _apiClient.sendHeartbeat(
          elderId: credentials.elderId,
          authToken: credentials.token,
          heartbeat: DeviceHeartbeatModel.fromDomain(heartbeat),
        );
      }

      final remaining = await _localDataSource.readPendingSyncQueue();
      return SyncSummary(
        syncedCyclesCount: syncedCount,
        remainingPendingCount: remaining.length,
        isConfigured: true,
        succeeded: remaining.isEmpty,
      );
    } catch (error, stackTrace) {
      AppLogger.error(
        _logTag,
        'Offline sync pass encountered an error; keeping local queue intact',
        error: error,
        stackTrace: stackTrace,
      );
      final remaining = await _localDataSource.readPendingSyncQueue();
      return SyncSummary(
        syncedCyclesCount: 0,
        remainingPendingCount: remaining.length,
        isConfigured: true,
        succeeded: false,
      );
    }
  }

  Future<RegisteredElderCredentials?> _ensureElderCredentials() async {
    final existingId =
        await _secureStorage.read(key: StorageKeys.elderDeviceId);
    final existingToken = await _secureStorage.read(key: StorageKeys.authToken);
    if (existingId != null &&
        existingId.isNotEmpty &&
        existingToken != null &&
        existingToken.isNotEmpty) {
      return RegisteredElderCredentials(
        elderId: existingId,
        token: existingToken,
      );
    }

    final registered = await _apiClient.registerElderDevice(
      deviceName: _deviceName,
      existingElderId: existingId,
    );
    if (registered == null) {
      return null;
    }

    await _secureStorage.write(
      key: StorageKeys.elderDeviceId,
      value: registered.elderId,
    );
    await _secureStorage.write(
      key: StorageKeys.authToken,
      value: registered.token,
    );
    return registered;
  }
}
