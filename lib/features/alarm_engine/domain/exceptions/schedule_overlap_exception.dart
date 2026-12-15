/// Thrown when adding or saving daily check-in slots that overlap with escalation windows.
class ScheduleOverlapException implements Exception {
  const ScheduleOverlapException({required this.minimumGapMinutes});

  final int minimumGapMinutes;

  @override
  String toString() =>
      'ScheduleOverlapException: Slots must be separated by at least $minimumGapMinutes minutes.';
}
