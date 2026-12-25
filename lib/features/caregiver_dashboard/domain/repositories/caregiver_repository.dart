import 'package:tameni/features/alarm_engine/domain/entities/alarm_schedule_config.dart';
import 'package:tameni/features/caregiver_dashboard/domain/entities/check_in_history_entry.dart';
import 'package:tameni/features/caregiver_dashboard/domain/entities/emergency_contact.dart';
import 'package:tameni/features/caregiver_dashboard/domain/entities/security_audit_log.dart';
import 'package:tameni/features/pairing/domain/entities/paired_session.dart';

/// RBAC-protected contract for caregiver dashboard configuration and audit logs.
abstract interface class CaregiverRepository {
  Future<AlarmScheduleConfig> updateScheduleWithAudit({
    required PairedSession? session,
    required AlarmScheduleConfig schedule,
    required DateTime now,
  });

  Future<List<EmergencyContact>> loadEmergencyContacts({
    required PairedSession? session,
  });

  Future<EmergencyContact> addEmergencyContact({
    required PairedSession? session,
    required String name,
    required String relationship,
    required String rawPhone,
    String? telegramUsername,
    String? personalMessage,
    required DateTime now,
  });

  Future<void> removeEmergencyContact({
    required PairedSession? session,
    required String contactId,
    required DateTime now,
  });

  Future<List<SecurityAuditLog>> loadAuditLogs({
    required PairedSession? session,
  });

  Future<void> recordCheckInHistory(CheckInHistoryEntry entry);

  Future<List<CheckInHistoryEntry>> loadCheckInHistory({
    required PairedSession? session,
  });

  Future<bool> loadLocationConsent();

  Future<void> setLocationConsent({
    required PairedSession? session,
    required bool enabled,
    required DateTime now,
  });

  Future<void> recordBiometricLockAudit({
    required PairedSession? session,
    required bool enabled,
    required DateTime now,
  });

  /// Returns `true` if emergency alert was recorded, or `false` if rate-limited.
  Future<bool> tryTriggerRateLimitedEmergencyAlert({
    required String cycleId,
    required DateTime now,
  });
}
