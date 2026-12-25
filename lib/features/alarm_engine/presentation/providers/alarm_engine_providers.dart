import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tameni/core/constants/storage_keys.dart';
import 'package:tameni/core/network/tameni_api_client.dart';
import 'package:tameni/core/utils/app_logger.dart';
import 'package:tameni/core/utils/core_providers.dart';
import 'package:tameni/features/alarm_engine/data/datasources/alarm_schedule_local_data_source.dart';
import 'package:tameni/features/alarm_engine/data/datasources/check_in_local_data_source.dart';
import 'package:tameni/features/alarm_engine/data/models/alarm_schedule_config_model.dart';
import 'package:tameni/features/alarm_engine/data/repositories/check_in_state_repository_impl.dart';
import 'package:tameni/features/alarm_engine/data/services/device_heartbeat_service.dart';
import 'package:tameni/features/alarm_engine/data/services/native_alarm_feedback_service.dart';
import 'package:tameni/features/alarm_engine/data/services/native_exact_alarm_scheduler.dart';
import 'package:tameni/features/alarm_engine/data/services/remote_offline_sync_service.dart';
import 'package:tameni/features/alarm_engine/domain/entities/alarm_permission_status.dart';
import 'package:tameni/features/alarm_engine/domain/entities/alarm_schedule_config.dart';
import 'package:tameni/features/alarm_engine/domain/entities/check_in_cycle.dart';
import 'package:tameni/features/alarm_engine/domain/entities/device_heartbeat.dart';
import 'package:tameni/features/alarm_engine/domain/entities/escalation_stage.dart';
import 'package:tameni/features/alarm_engine/domain/repositories/check_in_state_repository.dart';
import 'package:tameni/features/alarm_engine/domain/services/alarm_feedback_service.dart';
import 'package:tameni/features/alarm_engine/domain/services/exact_alarm_scheduler.dart';
import 'package:tameni/features/alarm_engine/domain/services/offline_sync_service.dart';
import 'package:tameni/features/app_gate/presentation/providers/app_gate_providers.dart';
import 'package:tameni/features/caregiver_dashboard/domain/entities/check_in_history_entry.dart';
import 'package:tameni/features/caregiver_dashboard/presentation/providers/caregiver_providers.dart';
import 'package:tameni/features/pairing/presentation/providers/pairing_providers.dart';

final checkInLocalDataSourceProvider = Provider<CheckInLocalDataSource>((ref) {
  return CheckInLocalDataSource(
    secureStorage: ref.watch(secureStorageProvider),
  );
});

final checkInRepositoryProvider = Provider<CheckInStateRepository>((ref) {
  return CheckInStateRepositoryImpl(
    localDataSource: ref.watch(checkInLocalDataSourceProvider),
  );
});

final alarmScheduleLocalDataSourceProvider =
    Provider<AlarmScheduleLocalDataSource>((ref) {
  return AlarmScheduleLocalDataSource(
    secureStorage: ref.watch(secureStorageProvider),
  );
});

final exactAlarmSchedulerProvider = Provider<ExactAlarmScheduler>((ref) {
  return NativeExactAlarmScheduler();
});

final alarmFeedbackServiceProvider = Provider<AlarmFeedbackService>((ref) {
  return const NativeAlarmFeedbackService();
});

final deviceHeartbeatServiceProvider = Provider<DeviceHeartbeatService>((ref) {
  return DeviceHeartbeatService(
    localDataSource: ref.watch(alarmScheduleLocalDataSourceProvider),
  );
});

final tameniApiClientProvider = Provider<TameniApiClient>((ref) {
  return TameniApiClient();
});

final offlineSyncServiceProvider = Provider<OfflineSyncService>((ref) {
  return RemoteOfflineSyncService(
    apiClient: ref.watch(tameniApiClientProvider),
    localDataSource: ref.watch(checkInLocalDataSourceProvider),
    checkInRepository: ref.watch(checkInRepositoryProvider),
    secureStorage: ref.watch(secureStorageProvider),
  );
});

/// Combined UI state for the active check-in cycle, schedule, permissions, and heartbeat.
class AlarmEngineState {
  const AlarmEngineState({
    required this.cycle,
    required this.schedule,
    required this.permissions,
    required this.heartbeat,
    required this.pendingSyncCount,
  });

  final CheckInCycle cycle;
  final AlarmScheduleConfig schedule;
  final AlarmPermissionStatus permissions;
  final DeviceHeartbeat heartbeat;
  final int pendingSyncCount;
}

final alarmEngineProvider =
    AsyncNotifierProvider<AlarmEngineNotifier, AlarmEngineState>(
  AlarmEngineNotifier.new,
);

/// Coordinates deterministic daily check-in cycles, native alarms, and heartbeat.
class AlarmEngineNotifier extends AsyncNotifier<AlarmEngineState> {
  static const String _logTag = 'AlarmEngineNotifier';
  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;

  @override
  FutureOr<AlarmEngineState> build() async {
    _listenForConnectivityRecovery();
    ref.onDispose(() {
      _connectivitySubscription?.cancel();
      _connectivitySubscription = null;
    });
    return _loadAndReconcile();
  }

  void _listenForConnectivityRecovery() {
    try {
      _connectivitySubscription?.cancel();
      _connectivitySubscription = Connectivity().onConnectivityChanged.listen(
        (results) {
          final hasNetwork =
              results.any((item) => item != ConnectivityResult.none);
          if (hasNetwork) {
            unawaited(flushOfflineQueue());
          }
        },
        onError: (Object error, StackTrace stackTrace) {
          AppLogger.warning(
            _logTag,
            'Connectivity listener error: $error',
          );
        },
      );
    } catch (error) {
      AppLogger.warning(
        _logTag,
        'Connectivity stream unavailable in current environment: $error',
      );
    }
  }

  Future<AlarmEngineState> _loadAndReconcile() async {
    final now = ref.read(clockProvider)();
    final scheduler = ref.read(exactAlarmSchedulerProvider);
    final scheduleData = ref.read(alarmScheduleLocalDataSourceProvider);
    final checkInRepo = ref.read(checkInRepositoryProvider);
    final heartbeatService = ref.read(deviceHeartbeatServiceProvider);

    await scheduler.initialize();
    final schedule = await scheduleData.readScheduleOrDefault(now: now);
    final existing = await checkInRepo.loadCurrentCycle();
    final dueSlot = schedule.latestDueSlotOnOrBefore(now);
    final upcomingSlot = schedule.nextUpcomingSlotAfter(now);

    final CheckInCycle cycle;
    if (existing != null && existing.currentStage.canBeAcknowledged) {
      cycle = (await checkInRepo.reconcileCycle(
            now: now,
            policy: schedule.policy,
          )) ??
          existing;
    } else if (existing != null &&
        existing.currentStage == EscalationStage.acknowledged) {
      if (dueSlot.scheduledUtc.isAfter(existing.scheduledAt) &&
          !now.isBefore(dueSlot.scheduledUtc)) {
        cycle = await checkInRepo.initializeOrRestoreCycle(
          cycleId: dueSlot.cycleId,
          scheduledAt: dueSlot.scheduledUtc,
          now: now,
          policy: schedule.policy,
        );
      } else {
        cycle = existing;
      }
    } else {
      cycle = await checkInRepo.initializeOrRestoreCycle(
        cycleId: upcomingSlot.cycleId,
        scheduledAt: upcomingSlot.scheduledUtc,
        now: now,
        policy: schedule.policy,
      );
    }

    if (schedule.isEnabled) {
      if (scheduler is NativeExactAlarmScheduler) {
        await scheduler.scheduleAllDailySlots(
          schedule: schedule,
          activeCycle: cycle,
          now: now,
        );
      } else if (cycle.currentStage == EscalationStage.acknowledged) {
        await scheduler.scheduleUpcomingSlotAlarm(
          nextSlotUtc: upcomingSlot.scheduledUtc,
          policy: schedule.policy,
        );
      } else {
        await scheduler.scheduleCycleAlarms(
          cycle: cycle,
          policy: schedule.policy,
        );
      }
    }

    // If the app opened/woke directly into an active alarm stage, start native alarm audio immediately.
    if (cycle.currentStage.requiresLoudUrgentAlarm) {
      unawaited(ref.read(alarmFeedbackServiceProvider).playUrgentAlarm());
    } else if (cycle.currentStage.requiresFullScreenWake) {
      unawaited(ref.read(alarmFeedbackServiceProvider).playGentleAlarm());
    }

    final permissions = await scheduler.checkPermissions();
    final heartbeat = await heartbeatService.captureHeartbeat(now: now);
    final pendingQueue = await checkInRepo.loadPendingSyncQueue();

    if (ref.read(tameniApiClientProvider).isConfigured) {
      unawaited(pullRemoteScheduleAndStatus());
    }

    return AlarmEngineState(
      cycle: cycle,
      schedule: schedule,
      permissions: permissions,
      heartbeat: heartbeat,
      pendingSyncCount: pendingQueue.length,
    );
  }

  /// Pulls Caregiver-updated schedule, consent, block status, and paired caregivers from backend.
  Future<void> pullRemoteScheduleAndStatus() async {
    try {
      final apiClient = ref.read(tameniApiClientProvider);
      if (!apiClient.isConfigured) return;

      final store = ref.read(secureStorageProvider);
      final elderId = await store.read(key: StorageKeys.elderDeviceId);
      final token = await store.read(key: StorageKeys.authToken);
      if (elderId == null ||
          elderId.isEmpty ||
          token == null ||
          token.isEmpty) {
        return;
      }

      final remote = await apiClient.fetchRemoteElderSchedule(
        elderId: elderId,
        elderToken: token,
      );
      if (remote == null) return;

      if (remote['isBlocked'] == true) {
        final reason = (remote['blockedReason'] as String? ?? '').trim();
        await ref.read(appGateProvider.notifier).setAccountBlocked(reason);
      }

      final rawCaregivers =
          remote['pairedCaregivers'] as List<dynamic>? ?? const <dynamic>[];
      final names = rawCaregivers
          .whereType<Map<String, dynamic>>()
          .map((c) => (c['name'] as String? ?? '').trim())
          .where((n) => n.isNotEmpty)
          .toList(growable: false);
      if (names.isNotEmpty) {
        ref
            .read(pairingControllerProvider.notifier)
            .updateLinkedCaregiverNames(names);
      }

      final rawSchedule = remote['schedule'];
      if (rawSchedule is Map<String, dynamic>) {
        final remoteModel = AlarmScheduleConfigModel.fromJson(rawSchedule);
        final remoteDomain = remoteModel.toDomain();
        final currentLocal = state.valueOrNull?.schedule;
        if (currentLocal == null ||
            remoteDomain.updatedAt.isAfter(currentLocal.updatedAt)) {
          await ref
              .read(alarmScheduleLocalDataSourceProvider)
              .writeSchedule(remoteDomain);
          await applyUpdatedSchedule(remoteDomain);
        }
      }
    } catch (error, stackTrace) {
      AppLogger.error(
        _logTag,
        'Pulling remote schedule on Elder phone failed safely',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  Future<void> refreshAndReconcile() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(_loadAndReconcile);
  }

  /// Lightweight foreground/resume check: flips to wake screen & plays native alarm if due.
  Future<void> reconcileForegroundState() async {
    final current = state.valueOrNull;
    if (current == null || !current.schedule.isEnabled) return;

    final now = ref.read(clockProvider)();
    final checkInRepo = ref.read(checkInRepositoryProvider);
    final feedback = ref.read(alarmFeedbackServiceProvider);
    final previousStage = current.cycle.currentStage;

    CheckInCycle updated = current.cycle;
    if (updated.currentStage == EscalationStage.acknowledged) {
      final dueSlot = current.schedule.latestDueSlotOnOrBefore(now);
      if (dueSlot.cycleId != updated.cycleId &&
          !dueSlot.scheduledUtc.isBefore(updated.scheduledAt) &&
          !now.isBefore(dueSlot.scheduledUtc)) {
        updated = await checkInRepo.initializeOrRestoreCycle(
          cycleId: dueSlot.cycleId,
          scheduledAt: dueSlot.scheduledUtc,
          now: now,
          policy: current.schedule.policy,
        );
      }
    } else {
      updated = (await checkInRepo.reconcileCycle(
            now: now,
            policy: current.schedule.policy,
          )) ??
          updated;
    }

    if (updated.currentStage == previousStage &&
        updated.cycleId == current.cycle.cycleId) {
      return;
    }

    if (updated.currentStage == EscalationStage.escalatedEmergency) {
      await ref.read(exactAlarmSchedulerProvider).cancelCycleAlarms();
      await _recordHistorySafely(updated, now);
      await ref
          .read(caregiverRepositoryProvider)
          .tryTriggerRateLimitedEmergencyAlert(
            cycleId: updated.cycleId,
            now: now,
          );
      unawaited(flushOfflineQueue());
    }

    if (updated.currentStage.requiresLoudUrgentAlarm) {
      unawaited(feedback.playUrgentAlarm());
    } else if (updated.currentStage.requiresFullScreenWake) {
      unawaited(feedback.playGentleAlarm());
    }

    final queue = await checkInRepo.loadPendingSyncQueue();
    state = AsyncData(
      AlarmEngineState(
        cycle: updated,
        schedule: current.schedule,
        permissions: current.permissions,
        heartbeat: current.heartbeat,
        pendingSyncCount: queue.length,
      ),
    );
  }

  Future<void> confirmSafeFromAlarm() async {
    final current = state.valueOrNull;
    if (current == null) return;

    final now = ref.read(clockProvider)();
    final feedback = ref.read(alarmFeedbackServiceProvider);
    final checkInRepo = ref.read(checkInRepositoryProvider);
    final scheduler = ref.read(exactAlarmSchedulerProvider);

    await feedback.stopAlarm();
    await feedback.playConfirmationFeedback();

    final updated = await checkInRepo.acknowledgeCheckIn(now: now);
    await scheduler.cancelCycleAlarms();
    if (current.schedule.isEnabled) {
      if (scheduler is NativeExactAlarmScheduler) {
        await scheduler.scheduleAllDailySlots(
          schedule: current.schedule,
          activeCycle: updated,
          now: now,
        );
      } else {
        final nextSlot = current.schedule.nextUpcomingSlotAfter(now);
        await scheduler.scheduleUpcomingSlotAlarm(
          nextSlotUtc: nextSlot.scheduledUtc,
          policy: current.schedule.policy,
        );
      }
    }
    await _recordHistorySafely(updated, now);

    final queue = await checkInRepo.loadPendingSyncQueue();
    state = AsyncData(
      AlarmEngineState(
        cycle: updated,
        schedule: current.schedule,
        permissions: current.permissions,
        heartbeat: current.heartbeat,
        pendingSyncCount: queue.length,
      ),
    );
    unawaited(flushOfflineQueue());
  }

  Future<void> confirmSafeProactively() async {
    final current = state.valueOrNull;
    if (current == null) return;

    final now = ref.read(clockProvider)();
    final feedback = ref.read(alarmFeedbackServiceProvider);
    final checkInRepo = ref.read(checkInRepositoryProvider);
    final scheduler = ref.read(exactAlarmSchedulerProvider);

    await feedback.playConfirmationFeedback();
    final updated = await checkInRepo.acknowledgeProactively(now: now);
    await scheduler.cancelCycleAlarms();
    if (current.schedule.isEnabled) {
      if (scheduler is NativeExactAlarmScheduler) {
        await scheduler.scheduleAllDailySlots(
          schedule: current.schedule,
          activeCycle: updated,
          now: now,
        );
      } else {
        final nextSlot = current.schedule.nextUpcomingSlotAfter(now);
        await scheduler.scheduleUpcomingSlotAlarm(
          nextSlotUtc: nextSlot.scheduledUtc,
          policy: current.schedule.policy,
        );
      }
    }
    await _recordHistorySafely(updated, now);

    final queue = await checkInRepo.loadPendingSyncQueue();
    state = AsyncData(
      AlarmEngineState(
        cycle: updated,
        schedule: current.schedule,
        permissions: current.permissions,
        heartbeat: current.heartbeat,
        pendingSyncCount: queue.length,
      ),
    );
    unawaited(flushOfflineQueue());
  }

  Future<void> triggerStage1Now() async {
    final current = state.valueOrNull;
    if (current == null) return;

    final now = ref.read(clockProvider)();
    final checkInRepo = ref.read(checkInRepositoryProvider);
    final scheduler = ref.read(exactAlarmSchedulerProvider);
    final feedback = ref.read(alarmFeedbackServiceProvider);

    var working = current.cycle;
    if (working.currentStage == EscalationStage.acknowledged) {
      working = await checkInRepo.initializeOrRestoreCycle(
        cycleId: '${_cycleIdForLocalDate(now.toLocal())}_sim_${now.millisecondsSinceEpoch}',
        scheduledAt: now,
        now: now,
        policy: current.schedule.policy,
      );
    }

    if (working.currentStage == EscalationStage.idle) {
      working = await checkInRepo.triggerStage1(
        now: now,
        policy: current.schedule.policy,
      );
      await scheduler.scheduleCycleAlarms(
        cycle: working,
        policy: current.schedule.policy,
      );
      await feedback.playGentleAlarm();
    }

    final queue = await checkInRepo.loadPendingSyncQueue();
    state = AsyncData(
      AlarmEngineState(
        cycle: working,
        schedule: current.schedule,
        permissions: current.permissions,
        heartbeat: current.heartbeat,
        pendingSyncCount: queue.length,
      ),
    );
  }

  Future<bool> advanceEscalationStageNow() async {
    final current = state.valueOrNull;
    if (current == null) return false;

    final now = ref.read(clockProvider)();
    final checkInRepo = ref.read(checkInRepositoryProvider);
    final scheduler = ref.read(exactAlarmSchedulerProvider);
    final feedback = ref.read(alarmFeedbackServiceProvider);

    if (current.cycle.currentStage == EscalationStage.acknowledged ||
        current.cycle.currentStage == EscalationStage.escalatedEmergency) {
      return false;
    }

    final updated = await checkInRepo.escalate(
      now: now,
      policy: current.schedule.policy,
    );

    if (updated.currentStage.requiresLoudUrgentAlarm) {
      await feedback.playUrgentAlarm();
    } else if (updated.currentStage.requiresFullScreenWake) {
      await feedback.playGentleAlarm();
    }

    var alertSent = false;
    if (updated.currentStage == EscalationStage.escalatedEmergency) {
      await scheduler.cancelCycleAlarms();
      await _recordHistorySafely(updated, now);
      alertSent = await ref
          .read(caregiverRepositoryProvider)
          .tryTriggerRateLimitedEmergencyAlert(
            cycleId: updated.cycleId,
            now: now,
          );
      unawaited(flushOfflineQueue());
    } else {
      await scheduler.scheduleCycleAlarms(
        cycle: updated,
        policy: current.schedule.policy,
      );
    }

    final queue = await checkInRepo.loadPendingSyncQueue();
    state = AsyncData(
      AlarmEngineState(
        cycle: updated,
        schedule: current.schedule,
        permissions: current.permissions,
        heartbeat: current.heartbeat,
        pendingSyncCount: queue.length,
      ),
    );
    return alertSent;
  }

  Future<void> applyUpdatedSchedule(AlarmScheduleConfig newConfig) async {
    final current = state.valueOrNull;
    if (current == null) return;

    final now = ref.read(clockProvider)();
    final checkInRepo = ref.read(checkInRepositoryProvider);
    final scheduler = ref.read(exactAlarmSchedulerProvider);

    final nextOccurrence = newConfig.nextUpcomingSlotAfter(now);
    final isActivelyRinging =
        current.cycle.currentStage.requiresFullScreenWake;
    final updatedCycle = isActivelyRinging
        ? current.cycle.copyWith(
            scheduledAt: nextOccurrence.scheduledUtc,
          )
        : CheckInCycle.initial(
            cycleId: nextOccurrence.cycleId,
            scheduledAt: nextOccurrence.scheduledUtc,
            createdAt: now,
          );
    await checkInRepo.saveCycle(updatedCycle);

    if (newConfig.isEnabled) {
      if (scheduler is NativeExactAlarmScheduler) {
        await scheduler.scheduleAllDailySlots(
          schedule: newConfig,
          activeCycle: updatedCycle,
          now: now,
        );
      } else {
        await scheduler.scheduleCycleAlarms(
          cycle: updatedCycle,
          policy: newConfig.policy,
        );
      }
    } else {
      await scheduler.cancelCycleAlarms();
    }

    state = AsyncData(
      AlarmEngineState(
        cycle: updatedCycle,
        schedule: newConfig,
        permissions: current.permissions,
        heartbeat: current.heartbeat,
        pendingSyncCount: current.pendingSyncCount,
      ),
    );
  }

  Future<SyncSummary> flushOfflineQueue() async {
    final current = state.valueOrNull;
    final summary = await ref.read(offlineSyncServiceProvider).syncPendingData(
          heartbeat: current?.heartbeat,
        );
    final updatedCurrent = state.valueOrNull;
    if (updatedCurrent != null) {
      final reloadedCycle =
          await ref.read(checkInRepositoryProvider).loadCurrentCycle();
      state = AsyncData(
        AlarmEngineState(
          cycle: reloadedCycle ?? updatedCurrent.cycle,
          schedule: updatedCurrent.schedule,
          permissions: updatedCurrent.permissions,
          heartbeat: updatedCurrent.heartbeat,
          pendingSyncCount: summary.remainingPendingCount,
        ),
      );
    }
    if (summary.isConfigured) {
      unawaited(pullRemoteScheduleAndStatus());
    }
    return summary;
  }

  Future<void> requestNotifications() async {
    final scheduler = ref.read(exactAlarmSchedulerProvider);
    await scheduler.requestNotificationsPermission();
    await _refreshPermissionsOnly();
  }

  Future<void> requestExactAlarm() async {
    final scheduler = ref.read(exactAlarmSchedulerProvider);
    await scheduler.requestExactAlarmPermission();
    await _refreshPermissionsOnly();
  }

  Future<void> requestBatteryExemption() async {
    final scheduler = ref.read(exactAlarmSchedulerProvider);
    await scheduler.requestBatteryOptimizationExemption();
    await _refreshPermissionsOnly();
  }

  Future<void> _refreshPermissionsOnly() async {
    final current = state.valueOrNull;
    if (current == null) return;
    final permissions =
        await ref.read(exactAlarmSchedulerProvider).checkPermissions();
    state = AsyncData(
      AlarmEngineState(
        cycle: current.cycle,
        schedule: current.schedule,
        permissions: permissions,
        heartbeat: current.heartbeat,
        pendingSyncCount: current.pendingSyncCount,
      ),
    );
  }

  Future<void> _recordHistorySafely(CheckInCycle cycle, DateTime now) async {
    try {
      await ref.read(caregiverRepositoryProvider).recordCheckInHistory(
            CheckInHistoryEntry(
              cycleId: cycle.cycleId,
              finalStage: cycle.currentStage,
              timestamp: now.toUtc(),
              isSynced: !cycle.isPendingSync,
            ),
          );
    } catch (error, stackTrace) {
      AppLogger.error(
        _logTag,
        'Failed to record check-in history entry',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  String _cycleIdForLocalDate(DateTime localDate) {
    final y = localDate.year.toString().padLeft(4, '0');
    final m = localDate.month.toString().padLeft(2, '0');
    final d = localDate.day.toString().padLeft(2, '0');
    return 'cycle-$y-$m-$d';
  }
}
