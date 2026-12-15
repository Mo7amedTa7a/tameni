import 'package:tameni/core/constants/alarm_constants.dart';

/// Client-side rate limiter preventing accidental emergency alert storms.
class EmergencyAlertRateLimiter {
  const EmergencyAlertRateLimiter({
    this.cooldown = AlarmConstants.emergencyAlertCooldown,
  });

  final Duration cooldown;

  /// Returns `true` if enough time has elapsed since [lastAlertAt].
  bool canTriggerAlert({
    required DateTime? lastAlertAt,
    required DateTime now,
  }) {
    if (lastAlertAt == null) {
      return true;
    }
    final elapsed = now.toUtc().difference(lastAlertAt.toUtc());
    return !elapsed.isNegative && elapsed >= cooldown;
  }
}
