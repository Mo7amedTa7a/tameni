import 'package:tameni/core/utils/app_logger.dart';
import 'package:tameni/features/alarm_engine/data/datasources/check_in_local_data_source.dart';
import 'package:tameni/features/alarm_engine/data/models/check_in_cycle_model.dart';
import 'package:tameni/features/alarm_engine/domain/entities/check_in_cycle.dart';
import 'package:tameni/features/alarm_engine/domain/entities/escalation_policy.dart';
import 'package:tameni/features/alarm_engine/domain/repositories/check_in_state_repository.dart';
import 'package:tameni/features/alarm_engine/domain/services/check_in_state_machine.dart';

/// Encrypted persistence repository coordinating [CheckInStateMachine] transitions.
class CheckInStateRepositoryImpl implements CheckInStateRepository {
  CheckInStateRepositoryImpl({
    required CheckInLocalDataSource localDataSource,
    CheckInStateMachine stateMachine = const CheckInStateMachine(),
  })  : _localDataSource = localDataSource,
        _stateMachine = stateMachine;

  static const String _logTag = 'CheckInStateRepo';
  final CheckInLocalDataSource _localDataSource;
  final CheckInStateMachine _stateMachine;

  @override
  Future<CheckInCycle?> loadCurrentCycle() async {
    final model = await _localDataSource.readActiveCycle();
    return model?.toDomain();
  }

  @override
  Future<void> saveCycle(CheckInCycle cycle) async {
    final model = CheckInCycleModel.fromDomain(cycle);
    await _localDataSource.writeActiveCycle(model);
    if (cycle.isPendingSync) {
      await _localDataSource.upsertPendingSyncCycle(model);
    }
  }

  @override
  Future<CheckInCycle> initializeOrRestoreCycle({
    required String cycleId,
    required DateTime scheduledAt,
    required DateTime now,
    EscalationPolicy policy = const EscalationPolicy(),
  }) async {
    final existing = await loadCurrentCycle();
    if (existing != null && existing.cycleId == cycleId) {
      final reconciled = _stateMachine.reconcileAfterWakeOrReboot(
        existing,
        now: now,
        policy: policy,
      );
      if (reconciled != existing) {
        await saveCycle(reconciled);
      }
      return reconciled;
    }

    final created = _stateMachine.startNewDailyCycle(
      cycleId: cycleId,
      scheduledAt: scheduledAt,
      now: now,
    );
    final reconciled = _stateMachine.reconcileAfterWakeOrReboot(
      created,
      now: now,
      policy: policy,
    );
    await saveCycle(reconciled);
    return reconciled;
  }

  @override
  Future<CheckInCycle> triggerStage1({
    required DateTime now,
    EscalationPolicy policy = const EscalationPolicy(),
  }) async {
    final active = await _requireActiveCycle();
    final updated = _stateMachine.triggerInitialAlarm(
      active,
      now: now,
      policy: policy,
    );
    await saveCycle(updated);
    return updated;
  }

  @override
  Future<CheckInCycle> escalate({
    required DateTime now,
    EscalationPolicy policy = const EscalationPolicy(),
  }) async {
    final active = await _requireActiveCycle();
    final updated = _stateMachine.escalateToNextStage(
      active,
      now: now,
      policy: policy,
    );
    await saveCycle(updated);
    return updated;
  }

  @override
  Future<CheckInCycle> acknowledgeCheckIn({required DateTime now}) async {
    final active = await _requireActiveCycle();
    final updated = _stateMachine.acknowledge(active, now: now);
    await saveCycle(updated);
    return updated;
  }

  @override
  Future<CheckInCycle> acknowledgeProactively({required DateTime now}) async {
    final active = await _requireActiveCycle();
    final updated = _stateMachine.acknowledgeProactively(active, now: now);
    await saveCycle(updated);
    return updated;
  }

  @override
  Future<CheckInCycle?> reconcileCycle({
    required DateTime now,
    EscalationPolicy policy = const EscalationPolicy(),
  }) async {
    final active = await loadCurrentCycle();
    if (active == null) {
      return null;
    }
    final reconciled = _stateMachine.reconcileAfterWakeOrReboot(
      active,
      now: now,
      policy: policy,
    );
    if (reconciled != active) {
      await saveCycle(reconciled);
    }
    return reconciled;
  }

  @override
  Future<List<CheckInCycle>> loadPendingSyncQueue() async {
    final models = await _localDataSource.readPendingSyncQueue();
    return models.map((item) => item.toDomain()).toList(growable: false);
  }

  @override
  Future<void> markCycleSynced(String cycleId) async {
    try {
      await _localDataSource.removePendingSyncCycle(cycleId);
      final active = await loadCurrentCycle();
      if (active != null && active.cycleId == cycleId && active.isPendingSync) {
        final synced = _stateMachine.markSynced(active);
        await _localDataSource.writeActiveCycle(
          CheckInCycleModel.fromDomain(synced),
        );
      }
    } catch (error, stackTrace) {
      AppLogger.error(
        _logTag,
        'Failed to mark cycle "$cycleId" as synced',
        error: error,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  Future<CheckInCycle> _requireActiveCycle() async {
    final active = await loadCurrentCycle();
    if (active == null) {
      throw StateError('No active check-in cycle found in encrypted storage');
    }
    return active;
  }
}
