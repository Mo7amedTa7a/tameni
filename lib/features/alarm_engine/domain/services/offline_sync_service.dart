import 'package:tameni/features/alarm_engine/domain/entities/device_heartbeat.dart';

/// Result of attempting to flush locally queued check-ins and heartbeat data.
class SyncSummary {
  const SyncSummary({
    required this.syncedCyclesCount,
    required this.remainingPendingCount,
    required this.isConfigured,
    required this.succeeded,
  });

  final int syncedCyclesCount;
  final int remainingPendingCount;
  final bool isConfigured;
  final bool succeeded;
}

/// Contract for offline-first synchronization of queued check-in cycles.
abstract interface class OfflineSyncService {
  Future<SyncSummary> syncPendingData({DeviceHeartbeat? heartbeat});
}
