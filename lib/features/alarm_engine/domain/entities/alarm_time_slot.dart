/// Represents a single daily check-in time slot (`HH:mm` in local time).
class AlarmTimeSlot implements Comparable<AlarmTimeSlot> {
  const AlarmTimeSlot({
    required this.hour,
    required this.minute,
  })  : assert(hour >= 0 && hour <= 23),
        assert(minute >= 0 && minute <= 59);

  final int hour;
  final int minute;

  int get minutesSinceMidnight => (hour * 60) + minute;

  String get formattedTime =>
      '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';

  String get slotCode =>
      '${hour.toString().padLeft(2, '0')}${minute.toString().padLeft(2, '0')}';

  /// Computes circular 24-hour distance in minutes between this slot and [other].
  int circularDistanceMinutes(AlarmTimeSlot other) {
    final diff = (minutesSinceMidnight - other.minutesSinceMidnight).abs();
    final wrap = 1440 - diff;
    return diff < wrap ? diff : wrap;
  }

  /// Generates evenly spaced slots within awake hours (`startHour..endHour`).
  static List<AlarmTimeSlot> generateAwakeIntervalSlots({
    int startHour = 9,
    int endHour = 21,
    required int intervalHours,
    int minute = 0,
  }) {
    assert(intervalHours >= 1);
    final slots = <AlarmTimeSlot>[];
    for (var h = startHour; h <= endHour; h += intervalHours) {
      slots.add(AlarmTimeSlot(hour: h, minute: minute));
    }
    return slots;
  }

  @override
  int compareTo(AlarmTimeSlot other) =>
      minutesSinceMidnight.compareTo(other.minutesSinceMidnight);

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AlarmTimeSlot &&
        other.hour == hour &&
        other.minute == minute;
  }

  @override
  int get hashCode => Object.hash(hour, minute);
}
