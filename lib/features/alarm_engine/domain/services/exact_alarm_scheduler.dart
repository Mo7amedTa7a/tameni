import 'package:tameni/features/alarm_engine/domain/entities/alarm_permission_status.dart';
import 'package:tameni/features/alarm_engine/domain/entities/check_in_cycle.dart';
import 'package:tameni/features/alarm_engine/domain/entities/escalation_policy.dart';

/// Abstraction over OS-native exact alarm scheduling and Doze permission checks.
abstract interface class ExactAlarmScheduler {
  /// Initializes native notification channels and background alarm manager.
  Future<void> initialize();

  /// Schedules exact native alarms/full-screen intents for remaining stages of [cycle].
  Future<void> scheduleCycleAlarms({
    required CheckInCycle cycle,
    required EscalationPolicy policy,
  });

  /// Cancels all pending stage alarms and notifications immediately.
  Future<void> cancelCycleAlarms();

  /// Schedules the next upcoming daily check-in slot once the current slot is acknowledged.
  Future<void> scheduleUpcomingSlotAlarm({
    required DateTime nextSlotUtc,
    required EscalationPolicy policy,
  });

  /// Checks current notification, exact alarm, and battery exemption status.
  Future<AlarmPermissionStatus> checkPermissions();

  Future<bool> requestNotificationsPermission();
  Future<bool> requestExactAlarmPermission();
  Future<bool> requestBatteryOptimizationExemption();
}
