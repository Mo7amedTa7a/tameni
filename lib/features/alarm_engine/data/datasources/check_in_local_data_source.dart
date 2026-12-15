import 'dart:convert';
import 'package:tameni/core/constants/storage_keys.dart';
import 'package:tameni/core/utils/app_logger.dart';
import 'package:tameni/core/utils/secure_storage_service.dart';
import 'package:tameni/features/alarm_engine/data/models/check_in_cycle_model.dart';

/// Encrypted local storage data source for check-in cycles and offline sync queue.
class CheckInLocalDataSource {
  CheckInLocalDataSource({required SecureKeyValueStore secureStorage})
      : _secureStorage = secureStorage;

  static const String _logTag = 'CheckInLocalDataSource';
  final SecureKeyValueStore _secureStorage;

  /// Loads the persisted active cycle, returning `null` if missing or unreadable.
  Future<CheckInCycleModel?> readActiveCycle() async {
    try {
      final raw = await _secureStorage.read(key: StorageKeys.activeCheckInCycle);
      if (raw == null || raw.trim().isEmpty) {
        return null;
      }
      final decoded = jsonDecode(raw);
      if (decoded is! Map) {
        AppLogger.warning(_logTag, 'Active cycle payload is not a JSON map');
        return null;
      }
      return CheckInCycleModel.fromJson(Map<String, dynamic>.from(decoded));
    } catch (error, stackTrace) {
      AppLogger.error(
        _logTag,
        'Failed to read or parse active check-in cycle',
        error: error,
        stackTrace: stackTrace,
      );
      return null;
    }
  }

  /// Writes [cycle] to encrypted storage.
  Future<void> writeActiveCycle(CheckInCycleModel cycle) async {
    try {
      final encoded = jsonEncode(cycle.toJson());
      await _secureStorage.write(
        key: StorageKeys.activeCheckInCycle,
        value: encoded,
      );
    } catch (error, stackTrace) {
      AppLogger.error(
        _logTag,
        'Failed to persist active check-in cycle',
        error: error,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  /// Reads all cycles queued locally for backend sync while offline.
  Future<List<CheckInCycleModel>> readPendingSyncQueue() async {
    try {
      final raw = await _secureStorage.read(key: StorageKeys.pendingSyncCycles);
      if (raw == null || raw.trim().isEmpty) {
        return const <CheckInCycleModel>[];
      }
      final decoded = jsonDecode(raw);
      if (decoded is! List) {
        AppLogger.warning(_logTag, 'Pending sync queue payload is not a list');
        return const <CheckInCycleModel>[];
      }
      final result = <CheckInCycleModel>[];
      for (final item in decoded) {
        if (item is Map) {
          result.add(
            CheckInCycleModel.fromJson(Map<String, dynamic>.from(item)),
          );
        }
      }
      return result;
    } catch (error, stackTrace) {
      AppLogger.error(
        _logTag,
        'Failed to read or parse pending sync queue',
        error: error,
        stackTrace: stackTrace,
      );
      return const <CheckInCycleModel>[];
    }
  }

  /// Adds or updates [cycle] inside the encrypted offline pending-sync queue.
  Future<void> upsertPendingSyncCycle(CheckInCycleModel cycle) async {
    try {
      final existing = await readPendingSyncQueue();
      final updated = <CheckInCycleModel>[
        for (final item in existing)
          if (item.cycleId != cycle.cycleId) item,
        cycle,
      ];
      await _writePendingQueue(updated);
    } catch (error, stackTrace) {
      AppLogger.error(
        _logTag,
        'Failed to enqueue cycle "${cycle.cycleId}" for sync',
        error: error,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  /// Removes [cycleId] from the offline pending-sync queue once synced.
  Future<void> removePendingSyncCycle(String cycleId) async {
    try {
      final existing = await readPendingSyncQueue();
      final filtered = existing
          .where((item) => item.cycleId != cycleId)
          .toList(growable: false);
      await _writePendingQueue(filtered);
    } catch (error, stackTrace) {
      AppLogger.error(
        _logTag,
        'Failed to remove synced cycle "$cycleId" from queue',
        error: error,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  Future<void> _writePendingQueue(List<CheckInCycleModel> queue) async {
    final encoded = jsonEncode(
      queue.map((item) => item.toJson()).toList(growable: false),
    );
    await _secureStorage.write(
      key: StorageKeys.pendingSyncCycles,
      value: encoded,
    );
  }
}
