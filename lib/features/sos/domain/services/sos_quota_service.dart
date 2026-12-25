/// Deterministic daily SOS quota enforcer (default: max 2 SOS alerts per 24h).
class SosQuotaService {
  const SosQuotaService({this.maxPerDay = 2});

  final int maxPerDay;

  List<DateTime> filterLast24Hours(List<DateTime> timestamps, DateTime now) {
    final cutoff = now.toUtc().subtract(const Duration(hours: 24));
    return timestamps
        .map((t) => t.toUtc())
        .where((t) => !t.isBefore(cutoff))
        .toList(growable: false);
  }

  int usedToday(List<DateTime> timestamps, DateTime now) =>
      filterLast24Hours(timestamps, now).length;

  int remainingToday(List<DateTime> timestamps, DateTime now) {
    final rem = maxPerDay - usedToday(timestamps, now);
    return rem < 0 ? 0 : rem;
  }

  bool canTrigger(List<DateTime> timestamps, DateTime now) =>
      remainingToday(timestamps, now) > 0;
}
