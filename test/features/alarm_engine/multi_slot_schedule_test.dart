import 'package:flutter_test/flutter_test.dart';
import 'package:tameni/features/alarm_engine/data/models/alarm_schedule_config_model.dart';
import 'package:tameni/features/alarm_engine/domain/entities/alarm_schedule_config.dart';
import 'package:tameni/features/alarm_engine/domain/entities/alarm_time_slot.dart';
import 'package:tameni/features/alarm_engine/domain/exceptions/schedule_overlap_exception.dart';

void main() {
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
  });
}
