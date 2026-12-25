import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tameni/core/network/tameni_api_client.dart';
import 'package:tameni/core/utils/core_providers.dart';
import 'package:tameni/core/utils/secure_storage_service.dart';
import 'package:tameni/features/alarm_engine/data/datasources/alarm_schedule_local_data_source.dart';
import 'package:tameni/features/alarm_engine/data/models/alarm_schedule_config_model.dart';
import 'package:tameni/features/alarm_engine/data/services/device_heartbeat_service.dart';
import 'package:tameni/features/alarm_engine/domain/entities/alarm_permission_status.dart';
import 'package:tameni/features/alarm_engine/domain/entities/alarm_schedule_config.dart';
import 'package:tameni/features/alarm_engine/domain/entities/alarm_time_slot.dart';
import 'package:tameni/features/alarm_engine/domain/entities/check_in_cycle.dart';
import 'package:tameni/features/alarm_engine/domain/entities/device_heartbeat.dart';
import 'package:tameni/features/alarm_engine/domain/entities/escalation_policy.dart';
import 'package:tameni/features/alarm_engine/domain/entities/escalation_stage.dart';
import 'package:tameni/features/alarm_engine/domain/exceptions/schedule_overlap_exception.dart';
import 'package:tameni/features/alarm_engine/domain/services/alarm_feedback_service.dart';
import 'package:tameni/features/alarm_engine/domain/services/exact_alarm_scheduler.dart';
import 'package:tameni/features/alarm_engine/presentation/providers/alarm_engine_providers.dart';

class _MemStore implements SecureKeyValueStore {
  final Map<String, String> data = <String, String>{};
  @override
  Future<bool> containsKey({required String key}) async => data.containsKey(key);
  @override
  Future<void> delete({required String key}) async => data.remove(key);
  @override
  Future<String?> read({required String key}) async => data[key];
  @override
  Future<void> write({required String key, required String value}) async =>
      data[key] = value;
}

class _StubScheduler implements ExactAlarmScheduler {
  @override
  Future<void> initialize() async {}
  @override
  Future<void> scheduleCycleAlarms({
    required CheckInCycle cycle,
    required EscalationPolicy policy,
  }) async {}
  @override
  Future<void> scheduleUpcomingSlotAlarm({
    required DateTime nextSlotUtc,
    required EscalationPolicy policy,
  }) async {}
  @override
  Future<void> cancelCycleAlarms() async {}
  @override
  Future<AlarmPermissionStatus> checkPermissions() async =>
      const AlarmPermissionStatus.allGranted();
  @override
  Future<bool> requestBatteryOptimizationExemption() async => true;
  @override
  Future<bool> requestExactAlarmPermission() async => true;
  @override
  Future<bool> requestNotificationsPermission() async => true;
}

class _SpyAudio implements AlarmFeedbackService {
  int gentleCalls = 0;
  int urgentCalls = 0;
  int stopCalls = 0;
  int confirmCalls = 0;

  @override
  Future<void> playGentleAlarm() async => gentleCalls++;
  @override
  Future<void> playUrgentAlarm() async => urgentCalls++;
  @override
  Future<void> stopAlarm() async => stopCalls++;
  @override
  Future<void> playConfirmationFeedback() async => confirmCalls++;
}

class _StaticHb extends DeviceHeartbeatService {
  _StaticHb(SecureKeyValueStore s)
      : super(localDataSource: AlarmScheduleLocalDataSource(secureStorage: s));
  @override
  Future<DeviceHeartbeat> captureHeartbeat({DateTime? now}) async =>
      DeviceHeartbeat(
        batteryPercent: 80,
        isOnline: true,
        recordedAt: (now ?? DateTime.now()).toUtc(),
      );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Multi-slot AlarmScheduleConfig & AlarmTimeSlot', () {
    test('generates evenly spaced awake-hour interval presets', () {
      final twice = AlarmTimeSlot.generateAwakeIntervalSlots(intervalHours: 12);
      expect(
        twice.map((s) => s.formattedTime),
        const <String>['09:00', '21:00'],
      );

      final thrice = AlarmTimeSlot.generateAwakeIntervalSlots(intervalHours: 6);
      expect(
        thrice.map((s) => s.formattedTime),
        const <String>['09:00', '15:00', '21:00'],
      );

      final fourTimes =
          AlarmTimeSlot.generateAwakeIntervalSlots(intervalHours: 4);
      expect(
        fourTimes.map((s) => s.formattedTime),
        const <String>['09:00', '13:00', '17:00', '21:00'],
      );
    });

    test('prevents overlapping escalation windows including midnight wrap-around', () {
      final config = AlarmScheduleConfig(
        slots: const <AlarmTimeSlot>[AlarmTimeSlot(hour: 9, minute: 0)],
        updatedAt: DateTime.utc(2026, 12, 16),
        updatedByActorId: 'cg-1',
      );
      expect(config.minimumSlotGapMinutes, 75);

      // 09:45 is only 45m away from 09:00 -> rejected
      expect(
        () => config.withAddedSlot(const AlarmTimeSlot(hour: 9, minute: 45)),
        throwsA(isA<ScheduleOverlapException>()),
      );

      // 15:00 & 21:00 are cleanly spaced -> accepted & sorted
      final multi = config
          .withAddedSlot(const AlarmTimeSlot(hour: 21, minute: 0))
          .withAddedSlot(const AlarmTimeSlot(hour: 15, minute: 0));
      expect(multi.formattedAllSlots, '09:00 • 15:00 • 21:00');

      // Midnight wrap-around overlap check: 23:30 + 00:15 (45m apart) -> rejected
      final lateNight = AlarmScheduleConfig(
        slots: const <AlarmTimeSlot>[AlarmTimeSlot(hour: 23, minute: 30)],
        updatedAt: DateTime.utc(2026, 12, 16),
        updatedByActorId: 'cg-1',
      );
      expect(
        () => lateNight.withAddedSlot(const AlarmTimeSlot(hour: 0, minute: 15)),
        throwsA(isA<ScheduleOverlapException>()),
      );
    });

    test('resolves nextUpcomingSlotAfter sequentially across slots and days', () {
      final config = AlarmScheduleConfig(
        slots: const <AlarmTimeSlot>[
          AlarmTimeSlot(hour: 9, minute: 0),
          AlarmTimeSlot(hour: 15, minute: 0),
          AlarmTimeSlot(hour: 21, minute: 0),
        ],
        updatedAt: DateTime.utc(2026, 12, 16),
        updatedByActorId: 'cg-1',
      );

      final morning = DateTime(2026, 12, 16, 8, 0);
      expect(config.nextUpcomingSlotAfter(morning).slot.formattedTime, '09:00');
      expect(
        config.nextUpcomingSlotAfter(morning).cycleId,
        'cycle-2026-12-16-0900',
      );

      final afternoon = DateTime(2026, 12, 16, 9, 10);
      expect(
        config.nextUpcomingSlotAfter(afternoon).slot.formattedTime,
        '15:00',
      );

      final night = DateTime(2026, 12, 16, 21, 5);
      final tomorrowFirst = config.nextUpcomingSlotAfter(night);
      expect(tomorrowFirst.slot.formattedTime, '09:00');
      expect(tomorrowFirst.cycleId, 'cycle-2026-12-17-0900');
    });

    test('AlarmScheduleConfigModel round-trips multi-slot and legacy JSON', () {
      final config = AlarmScheduleConfig(
        slots: const <AlarmTimeSlot>[
          AlarmTimeSlot(hour: 9, minute: 0),
          AlarmTimeSlot(hour: 15, minute: 0),
          AlarmTimeSlot(hour: 21, minute: 0),
        ],
        updatedAt: DateTime.utc(2026, 12, 16),
        updatedByActorId: 'cg-1',
      );

      final json = AlarmScheduleConfigModel.fromDomain(config).toJson();
      final decoded = AlarmScheduleConfigModel.fromJson(json).toDomain();
      expect(decoded, config);

      // Legacy single-slot JSON without `slots` array
      final legacy = AlarmScheduleConfigModel.fromJson(<String, dynamic>{
        'hour': 10,
        'minute': 30,
        'updatedAt': '2026-12-16T00:00:00.000Z',
        'updatedByActorId': 'cg-legacy',
      }).toDomain();
      expect(legacy.slots.length, 1);
      expect(legacy.formattedTime, '10:30');
    });

    test(
      'scheduled alarm set after prior ACKNOWLEDGED rings automatically on time with sound and escalates if untouched',
      () async {
        final store = _MemStore();
        final spyAudio = _SpyAudio();
        var currentNow = DateTime(2026, 12, 26, 1, 10);

        final container = ProviderContainer(
          overrides: [
            secureStorageProvider.overrideWithValue(store),
            clockProvider.overrideWithValue(() => currentNow),
            exactAlarmSchedulerProvider.overrideWithValue(_StubScheduler()),
            alarmFeedbackServiceProvider.overrideWithValue(spyAudio),
            deviceHeartbeatServiceProvider.overrideWithValue(_StaticHb(store)),
            tameniApiClientProvider.overrideWithValue(
              TameniApiClient(baseUrl: ''),
            ),
          ],
        );
        addTearDown(container.dispose);

        await container.read(alarmEngineProvider.future);
        final notifier = container.read(alarmEngineProvider.notifier);

        // 1. Elder proactively confirms earlier today -> ACKNOWLEDGED
        await notifier.confirmSafeProactively();
        expect(
          container.read(alarmEngineProvider).valueOrNull?.cycle.currentStage,
          EscalationStage.acknowledged,
        );

        // 2. Caregiver sets a multi-slot schedule with a new alarm 2 minutes from now (01:12) + 09:00 + 21:00
        final newSchedule = AlarmScheduleConfig(
          slots: const <AlarmTimeSlot>[
            AlarmTimeSlot(hour: 1, minute: 12),
            AlarmTimeSlot(hour: 9, minute: 0),
            AlarmTimeSlot(hour: 21, minute: 0),
          ],
          policy: const EscalationPolicy(
            stage1Duration: Duration(minutes: 2),
            stage2Duration: Duration(minutes: 2),
            stage3Duration: Duration(minutes: 2),
          ),
          updatedAt: currentNow.toUtc(),
          updatedByActorId: 'cg-test',
        );
        await notifier.applyUpdatedSchedule(newSchedule);
        expect(
          container.read(alarmEngineProvider).valueOrNull?.cycle.currentStage,
          EscalationStage.idle,
        );

        // 3. Time reaches 01:12 -> user does NOT press anything -> alarm rings automatically!
        currentNow = DateTime(2026, 12, 26, 1, 12, 1);
        await notifier.reconcileForegroundState();
        expect(
          container.read(alarmEngineProvider).valueOrNull?.cycle.currentStage,
          EscalationStage.stage1Gentle,
        );
        expect(spyAudio.gentleCalls, 1);

        // 4. Still untouched after Stage 1 (2m) + Stage 2 (2m) -> Stage 3 Urgent rings loudly!
        currentNow = DateTime(2026, 12, 26, 1, 16, 1);
        await notifier.reconcileForegroundState();
        expect(
          container.read(alarmEngineProvider).valueOrNull?.cycle.currentStage,
          EscalationStage.stage3Urgent,
        );
        expect(spyAudio.urgentCalls, 1);

        // 5. Elder answers -> sound stops immediately & transitions to ACKNOWLEDGED.
        await notifier.confirmSafeFromAlarm();
        expect(
          container.read(alarmEngineProvider).valueOrNull?.cycle.currentStage,
          EscalationStage.acknowledged,
        );
        expect(spyAudio.stopCalls, greaterThanOrEqualTo(1));
        expect(spyAudio.confirmCalls, greaterThanOrEqualTo(1));

        // 6. Later at 09:00 (2nd slot of the same day!) -> rings again automatically!
        currentNow = DateTime(2026, 12, 26, 9, 0, 1);
        await notifier.reconcileForegroundState();
        expect(
          container.read(alarmEngineProvider).valueOrNull?.cycle.currentStage,
          EscalationStage.stage1Gentle,
        );
        expect(spyAudio.gentleCalls, 2);
      },
    );
  });
}
