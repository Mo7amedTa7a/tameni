import 'package:tameni/core/constants/alarm_constants.dart';
import 'package:tameni/features/alarm_engine/domain/entities/alarm_schedule_config.dart';
import 'package:tameni/features/alarm_engine/domain/entities/alarm_time_slot.dart';
import 'package:tameni/features/alarm_engine/domain/entities/escalation_policy.dart';
import 'package:tameni/features/alarm_engine/domain/entities/reminder_style.dart';

/// JSON adapter for [AlarmScheduleConfig] supporting multi-slot & legacy single-slot schemas.
class AlarmScheduleConfigModel {
  const AlarmScheduleConfigModel({
    required this.hour,
    required this.minute,
    required this.slots,
    required this.isEnabled,
    required this.stage1Minutes,
    required this.stage2Minutes,
    required this.stage3Minutes,
    this.reminderStyle = ReminderStyle.fullScreenCall,
    this.stage2AfterMinutes = 2880,
    required this.updatedAt,
    required this.updatedByActorId,
  });

  factory AlarmScheduleConfigModel.fromDomain(AlarmScheduleConfig entity) {
    return AlarmScheduleConfigModel(
      hour: entity.hour,
      minute: entity.minute,
      slots: entity.slots,
      isEnabled: entity.isEnabled,
      stage1Minutes: entity.policy.stage1Duration.inMinutes,
      stage2Minutes: entity.policy.stage2Duration.inMinutes,
      stage3Minutes: entity.policy.stage3Duration.inMinutes,
      reminderStyle: entity.reminderStyle,
      stage2AfterMinutes: entity.stage2AfterMinutes,
      updatedAt: entity.updatedAt.toUtc(),
      updatedByActorId: entity.updatedByActorId,
    );
  }

  factory AlarmScheduleConfigModel.fromJson(Map<String, dynamic> json) {
    final fallbackHour =
        json['hour'] as int? ?? AlarmConstants.defaultDailyAlarmHour;
    final fallbackMinute =
        json['minute'] as int? ?? AlarmConstants.defaultDailyAlarmMinute;

    final rawSlots = json['slots'];
    final parsedSlots = <AlarmTimeSlot>[];
    if (rawSlots is List) {
      for (final item in rawSlots) {
        if (item is Map) {
          final h = (item['hour'] as num?)?.toInt();
          final m = (item['minute'] as num?)?.toInt();
          if (h != null &&
              m != null &&
              h >= 0 &&
              h <= 23 &&
              m >= 0 &&
              m <= 59) {
            parsedSlots.add(AlarmTimeSlot(hour: h, minute: m));
          }
        }
      }
    }

    if (parsedSlots.isEmpty) {
      parsedSlots.add(AlarmTimeSlot(hour: fallbackHour, minute: fallbackMinute));
    }

    return AlarmScheduleConfigModel(
      hour: parsedSlots.first.hour,
      minute: parsedSlots.first.minute,
      slots: parsedSlots,
      isEnabled: json['isEnabled'] as bool? ?? true,
      stage1Minutes: json['stage1Minutes'] as int? ??
          AlarmConstants.defaultStage1ToStage2Delay.inMinutes,
      stage2Minutes: json['stage2Minutes'] as int? ??
          AlarmConstants.defaultStage2ToStage3Delay.inMinutes,
      stage3Minutes: json['stage3Minutes'] as int? ??
          AlarmConstants.defaultStage3ToEmergencyDelay.inMinutes,
      reminderStyle:
          ReminderStyle.fromWireValue(json['reminderStyle'] as String?),
      stage2AfterMinutes: json['stage2AfterMinutes'] as int? ?? 2880,
      updatedAt: DateTime.parse(json['updatedAt'] as String).toUtc(),
      updatedByActorId: json['updatedByActorId'] as String? ?? 'system',
    );
  }

  final int hour;
  final int minute;
  final List<AlarmTimeSlot> slots;
  final bool isEnabled;
  final int stage1Minutes;
  final int stage2Minutes;
  final int stage3Minutes;
  final ReminderStyle reminderStyle;
  final int stage2AfterMinutes;
  final DateTime updatedAt;
  final String updatedByActorId;

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'hour': hour,
      'minute': minute,
      'slots': slots
          .map((s) => <String, int>{'hour': s.hour, 'minute': s.minute})
          .toList(growable: false),
      'isEnabled': isEnabled,
      'stage1Minutes': stage1Minutes,
      'stage2Minutes': stage2Minutes,
      'stage3Minutes': stage3Minutes,
      'reminderStyle': reminderStyle.wireValue,
      'stage2AfterMinutes': stage2AfterMinutes,
      'updatedAt': updatedAt.toUtc().toIso8601String(),
      'updatedByActorId': updatedByActorId,
    };
  }

  AlarmScheduleConfig toDomain() {
    return AlarmScheduleConfig(
      hour: hour,
      minute: minute,
      slots: slots,
      isEnabled: isEnabled,
      policy: EscalationPolicy(
        stage1Duration: Duration(minutes: stage1Minutes > 0 ? stage1Minutes : 1),
        stage2Duration: Duration(minutes: stage2Minutes > 0 ? stage2Minutes : 1),
        stage3Duration: Duration(minutes: stage3Minutes > 0 ? stage3Minutes : 1),
      ),
      reminderStyle: reminderStyle,
      stage2AfterMinutes: stage2AfterMinutes > 0 ? stage2AfterMinutes : 2880,
      updatedAt: updatedAt,
      updatedByActorId: updatedByActorId,
    );
  }
}
