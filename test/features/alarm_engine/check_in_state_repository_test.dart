import 'package:flutter_test/flutter_test.dart';
import 'package:tameni/core/constants/storage_keys.dart';
import 'package:tameni/core/utils/phone_sanitizer.dart';
import 'package:tameni/core/utils/secure_storage_service.dart';
import 'package:tameni/features/alarm_engine/data/datasources/check_in_local_data_source.dart';
import 'package:tameni/features/alarm_engine/data/repositories/check_in_state_repository_impl.dart';
import 'package:tameni/features/alarm_engine/domain/entities/escalation_policy.dart';
import 'package:tameni/features/alarm_engine/domain/entities/escalation_stage.dart';

class _InMemorySecureStore implements SecureKeyValueStore {
  final Map<String, String> _backing = <String, String>{};

  @override
  Future<bool> containsKey({required String key}) async =>
      _backing.containsKey(key);

  @override
  Future<void> delete({required String key}) async => _backing.remove(key);

  @override
  Future<String?> read({required String key}) async => _backing[key];

  @override
  Future<void> write({required String key, required String value}) async {
    _backing[key] = value;
  }
}

void main() {
  late _InMemorySecureStore store;
  late CheckInStateRepositoryImpl repository;

  const policy = EscalationPolicy(
    stage1Duration: Duration(minutes: 30),
    stage2Duration: Duration(minutes: 15),
    stage3Duration: Duration(minutes: 15),
  );

  setUp(() {
    store = _InMemorySecureStore();
    repository = CheckInStateRepositoryImpl(
      localDataSource: CheckInLocalDataSource(secureStorage: store),
    );
  });

  group('CheckInStateRepositoryImpl (encrypted persistence)', () {
    test('persists cycle state across simulated app restarts', () async {
      final scheduledAt = DateTime.utc(2026, 12, 15, 9, 0);
      final createdAt = DateTime.utc(2026, 12, 15, 8, 0);

      await repository.initializeOrRestoreCycle(
        cycleId: 'cycle-2026-12-15',
        scheduledAt: scheduledAt,
        now: createdAt,
        policy: policy,
      );
      await repository.triggerStage1(now: scheduledAt, policy: policy);
      await repository.escalate(
        now: DateTime.utc(2026, 12, 15, 9, 30),
        policy: policy,
      );

      // Re-instantiate data source & repository reading from the same encrypted store.
      final restartedRepo = CheckInStateRepositoryImpl(
        localDataSource: CheckInLocalDataSource(secureStorage: store),
      );
      final restored = await restartedRepo.loadCurrentCycle();

      expect(restored, isNotNull);
      expect(restored!.cycleId, 'cycle-2026-12-15');
      expect(restored.currentStage, EscalationStage.stage2Reminder);
      expect(restored.nextEscalationAt, DateTime.utc(2026, 12, 15, 9, 45));
      expect(restored.history.length, 2);
    });

    test('queues acknowledged cycle offline and clears queue once synced', () async {
      final scheduledAt = DateTime.utc(2026, 12, 15, 9, 0);
      await repository.initializeOrRestoreCycle(
        cycleId: 'cycle-offline-ack',
        scheduledAt: scheduledAt,
        now: DateTime.utc(2026, 12, 15, 8, 0),
        policy: policy,
      );
      await repository.triggerStage1(now: scheduledAt, policy: policy);

      final acked = await repository.acknowledgeCheckIn(
        now: DateTime.utc(2026, 12, 15, 9, 3),
      );
      expect(acked.currentStage, EscalationStage.acknowledged);
      expect(acked.isPendingSync, isTrue);

      final queueBeforeSync = await repository.loadPendingSyncQueue();
      expect(queueBeforeSync.length, 1);
      expect(queueBeforeSync.first.cycleId, 'cycle-offline-ack');

      await repository.markCycleSynced('cycle-offline-ack');

      final queueAfterSync = await repository.loadPendingSyncQueue();
      expect(queueAfterSync, isEmpty);

      final currentAfterSync = await repository.loadCurrentCycle();
      expect(currentAfterSync?.isPendingSync, isFalse);
    });

    test('recovers safely when encrypted storage contains corrupted JSON', () async {
      await store.write(
        key: StorageKeys.activeCheckInCycle,
        value: '{corrupted-json',
      );
      await store.write(
        key: StorageKeys.pendingSyncCycles,
        value: 'not-a-json-array',
      );

      expect(await repository.loadCurrentCycle(), isNull);
      expect(await repository.loadPendingSyncQueue(), isEmpty);
    });
  });

  group('PhoneSanitizer', () {
    test('validates, normalizes to E.164, and masks sensitive digits', () {
      expect(PhoneSanitizer.sanitizeToE164('0020 101-234-5678'), '+201012345678');
      expect(PhoneSanitizer.sanitizeToE164('+966 50 123 4567'), '+966501234567');
      expect(PhoneSanitizer.sanitizeToE164('01012345678'), isNull);
      expect(PhoneSanitizer.maskForDisplay('+201012345678'), '+20******5678');
    });
  });
}
