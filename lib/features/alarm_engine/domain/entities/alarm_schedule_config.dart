import 'package:tameni/core/constants/alarm_constants.dart';
import 'package:tameni/features/alarm_engine/domain/entities/alarm_time_slot.dart';
import 'package:tameni/features/alarm_engine/domain/entities/escalation_policy.dart';
import 'package:tameni/features/alarm_engine/domain/entities/reminder_style.dart';
import 'package:tameni/features/alarm_engine/domain/exceptions/schedule_overlap_exception.dart';

/// Resolved occurrence of a specific daily slot with its deterministic cycle ID.
class AlarmSlotOccurrence {
  const AlarmSlotOccurrence({
    required this.cycleId,
    required this.scheduledUtc,
    required this.slot,
  });

  final String cycleId;
  final DateTime scheduledUtc;
  final AlarmTimeSlot slot;
}

/// Persisted daily check-in alarm schedule supporting single or multiple daily slots.
class AlarmScheduleConfig {
  AlarmScheduleConfig({
    int hour = AlarmConstants.defaultDailyAlarmHour,
    int minute = AlarmConstants.defaultDailyAlarmMinute,
    List<AlarmTimeSlot>? slots,
    this.isEnabled = true,
    this.policy = const EscalationPolicy(),
    this.reminderStyle = ReminderStyle.fullScreenCall,
    this.stage2AfterMinutes = 2880,
    required this.updatedAt,
    required this.updatedByActorId,
  }) : slots = _normalizeSlots(
          slots ?? <AlarmTimeSlot>[AlarmTimeSlot(hour: hour, minute: minute)],
        );

  final List<AlarmTimeSlot> slots;
  final bool isEnabled;
  final EscalationPolicy policy;
  final ReminderStyle reminderStyle;
  final int stage2AfterMinutes;
  final DateTime updatedAt;
  final String updatedByActorId;

  /// Primary slot hour (first slot of the day) for backward compatibility.
  int get hour => slots.first.hour;

  /// Primary slot minute (first slot of the day) for backward compatibility.
  int get minute => slots.first.minute;

  /// Minimum required separation between any two daily slots to avoid escalation overlap.
  int get minimumSlotGapMinutes =>
      policy.stage1Duration.inMinutes +
      policy.stage2Duration.inMinutes +
      policy.stage3Duration.inMinutes +
      AlarmConstants.minSlotBufferMinutes;

  /// Formats the primary slot as `HH:mm`.
  String get formattedTime => slots.first.formattedTime;

  /// Formats all configured daily slots separated by ` • `.
  String get formattedAllSlots =>
      slots.map((slot) => slot.formattedTime).join(' • ');

  /// Computes the strictly next local occurrence across all configured slots after [now].
  DateTime nextScheduledUtc(DateTime now) =>
      nextUpcomingSlotAfter(now).scheduledUtc;

  /// Returns the earliest upcoming slot occurrence strictly after [now].
  AlarmSlotOccurrence nextUpcomingSlotAfter(DateTime now) {
    final localNow = now.toLocal();
    for (final dayDelta in <int>[0, 1]) {
      final baseDay = DateTime(
        localNow.year,
        localNow.month,
        localNow.day + dayDelta,
      );
      for (final slot in slots) {
        final candidateLocal = DateTime(
          baseDay.year,
          baseDay.month,
          baseDay.day,
          slot.hour,
          slot.minute,
        );
        if (candidateLocal.isAfter(localNow)) {
          return AlarmSlotOccurrence(
            cycleId: _cycleIdForLocalSlot(candidateLocal, slot),
            scheduledUtc: candidateLocal.toUtc(),
            slot: slot,
          );
        }
      }
    }
    final fallbackLocal = DateTime(
      localNow.year,
      localNow.month,
      localNow.day + 1,
      hour,
      minute,
    );
    return AlarmSlotOccurrence(
      cycleId: _cycleIdForLocalSlot(fallbackLocal, slots.first),
      scheduledUtc: fallbackLocal.toUtc(),
      slot: slots.first,
    );
  }

  /// Returns the most recent slot occurrence at or before [now] (checking today & yesterday).
  AlarmSlotOccurrence latestDueSlotOnOrBefore(DateTime now) {
    final localNow = now.toLocal();
    for (final dayDelta in <int>[0, -1]) {
      final baseDay = DateTime(
        localNow.year,
        localNow.month,
        localNow.day + dayDelta,
      );
      for (var i = slots.length - 1; i >= 0; i--) {
        final slot = slots[i];
        final candidateLocal = DateTime(
          baseDay.year,
          baseDay.month,
          baseDay.day,
          slot.hour,
          slot.minute,
        );
        if (!candidateLocal.isAfter(localNow)) {
          return AlarmSlotOccurrence(
            cycleId: _cycleIdForLocalSlot(candidateLocal, slot),
            scheduledUtc: candidateLocal.toUtc(),
            slot: slot,
          );
        }
      }
    }
    return nextUpcomingSlotAfter(now);
  }

  bool canAddSlot(AlarmTimeSlot candidate) {
    if (slots.length >= AlarmConstants.maxDailyAlarmSlots) {
      return false;
    }
    for (final existing in slots) {
      if (existing.circularDistanceMinutes(candidate) < minimumSlotGapMinutes) {
        return false;
      }
    }
    return true;
  }

  AlarmScheduleConfig withAddedSlot(AlarmTimeSlot candidate) {
    if (!canAddSlot(candidate)) {
      throw ScheduleOverlapException(minimumGapMinutes: minimumSlotGapMinutes);
    }
    return copyWith(slots: <AlarmTimeSlot>[...slots, candidate]);
  }

  AlarmScheduleConfig withRemovedSlot(AlarmTimeSlot target) {
    if (slots.length <= 1) {
      return this;
    }
    final remaining = slots.where((item) => item != target).toList();
    if (remaining.isEmpty) {
      return this;
    }
    return copyWith(slots: remaining);
  }

  AlarmScheduleConfig withReplacedSlot(
    AlarmTimeSlot oldSlot,
    AlarmTimeSlot newSlot,
  ) {
    final others = slots.where((item) => item != oldSlot).toList();
    for (final existing in others) {
      if (existing.circularDistanceMinutes(newSlot) < minimumSlotGapMinutes) {
        throw ScheduleOverlapException(
          minimumGapMinutes: minimumSlotGapMinutes,
        );
      }
    }
    return copyWith(slots: <AlarmTimeSlot>[...others, newSlot]);
  }

  AlarmScheduleConfig withValidatedSlots(List<AlarmTimeSlot> candidateSlots) {
    final normalized = _normalizeSlots(candidateSlots);
    for (var i = 0; i < normalized.length; i++) {
      for (var j = i + 1; j < normalized.length; j++) {
        if (normalized[i].circularDistanceMinutes(normalized[j]) <
            minimumSlotGapMinutes) {
          throw ScheduleOverlapException(
            minimumGapMinutes: minimumSlotGapMinutes,
          );
        }
      }
    }
    return copyWith(slots: normalized);
  }

  AlarmScheduleConfig copyWith({
    int? hour,
    int? minute,
    List<AlarmTimeSlot>? slots,
    bool? isEnabled,
    EscalationPolicy? policy,
    ReminderStyle? reminderStyle,
    int? stage2AfterMinutes,
    DateTime? updatedAt,
    String? updatedByActorId,
  }) {
    final resolvedSlots = slots ??
        ((hour != null || minute != null)
            ? <AlarmTimeSlot>[
                AlarmTimeSlot(
                  hour: hour ?? this.hour,
                  minute: minute ?? this.minute,
                ),
                ...this.slots.skip(1),
              ]
            : this.slots);

    return AlarmScheduleConfig(
      slots: resolvedSlots,
      isEnabled: isEnabled ?? this.isEnabled,
      policy: policy ?? this.policy,
      reminderStyle: reminderStyle ?? this.reminderStyle,
      stage2AfterMinutes: stage2AfterMinutes ?? this.stage2AfterMinutes,
      updatedAt: updatedAt ?? this.updatedAt,
      updatedByActorId: updatedByActorId ?? this.updatedByActorId,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AlarmScheduleConfig &&
        _slotsEqual(other.slots, slots) &&
        other.isEnabled == isEnabled &&
        other.policy == policy &&
        other.reminderStyle == reminderStyle &&
        other.stage2AfterMinutes == stage2AfterMinutes &&
        other.updatedAt == updatedAt &&
        other.updatedByActorId == updatedByActorId;
  }

  @override
  int get hashCode => Object.hash(
        Object.hashAll(slots),
        isEnabled,
        policy,
        reminderStyle,
        stage2AfterMinutes,
        updatedAt,
        updatedByActorId,
      );

  static List<AlarmTimeSlot> _normalizeSlots(List<AlarmTimeSlot> raw) {
    if (raw.isEmpty) {
      return const <AlarmTimeSlot>[
        AlarmTimeSlot(
          hour: AlarmConstants.defaultDailyAlarmHour,
          minute: AlarmConstants.defaultDailyAlarmMinute,
        ),
      ];
    }
    final unique = <int, AlarmTimeSlot>{};
    for (final slot in raw) {
      unique[slot.minutesSinceMidnight] = slot;
    }
    final sorted = unique.values.toList()..sort();
    return List<AlarmTimeSlot>.unmodifiable(sorted);
  }

  static String _cycleIdForLocalSlot(DateTime localDay, AlarmTimeSlot slot) {
    final y = localDay.year.toString().padLeft(4, '0');
    final m = localDay.month.toString().padLeft(2, '0');
    final d = localDay.day.toString().padLeft(2, '0');
    return 'cycle-$y-$m-$d-${slot.slotCode}';
  }

  static bool _slotsEqual(List<AlarmTimeSlot> a, List<AlarmTimeSlot> b) {
    if (identical(a, b)) return true;
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
