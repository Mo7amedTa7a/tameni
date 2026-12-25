/// Result of comparing local device clock against authoritative server UTC time.
class ClockDriftStatus {
  const ClockDriftStatus({
    required this.isChecked,
    required this.hasDrift,
    required this.drift,
    this.serverTimeUtc,
  });

  const ClockDriftStatus.unchecked()
      : isChecked = false,
        hasDrift = false,
        drift = Duration.zero,
        serverTimeUtc = null;

  final bool isChecked;
  final bool hasDrift;
  final Duration drift;
  final DateTime? serverTimeUtc;

  /// Rounded drift in whole minutes (at least 1 when [hasDrift] is true).
  int get driftMinutes {
    final mins = drift.inMinutes;
    if (hasDrift && mins < 1) return 1;
    return mins;
  }
}
