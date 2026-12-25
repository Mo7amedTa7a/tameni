import 'package:tameni/core/utils/phone_sanitizer.dart';
import 'package:tameni/features/alarm_engine/data/datasources/alarm_schedule_local_data_source.dart';
import 'package:tameni/features/alarm_engine/domain/entities/alarm_schedule_config.dart';
import 'package:tameni/features/caregiver_dashboard/data/datasources/caregiver_local_data_source.dart';
import 'package:tameni/features/caregiver_dashboard/data/models/check_in_history_entry_model.dart';
import 'package:tameni/features/caregiver_dashboard/data/models/emergency_contact_model.dart';
import 'package:tameni/features/caregiver_dashboard/data/models/security_audit_log_model.dart';
import 'package:tameni/features/caregiver_dashboard/domain/entities/check_in_history_entry.dart';
import 'package:tameni/features/caregiver_dashboard/domain/entities/emergency_contact.dart';
import 'package:tameni/features/caregiver_dashboard/domain/entities/security_audit_log.dart';
import 'package:tameni/features/caregiver_dashboard/domain/repositories/caregiver_repository.dart';
import 'package:tameni/features/caregiver_dashboard/domain/services/emergency_alert_rate_limiter.dart';
import 'package:tameni/features/pairing/domain/entities/paired_session.dart';
import 'package:tameni/features/pairing/domain/services/pairing_rbac_guard.dart';

/// RBAC-protected repository enforcing E.164 sanitization, audit trails, and rate limiting.
class CaregiverRepositoryImpl implements CaregiverRepository {
  CaregiverRepositoryImpl({
    required CaregiverLocalDataSource caregiverLocalDataSource,
    required AlarmScheduleLocalDataSource scheduleLocalDataSource,
    EmergencyAlertRateLimiter rateLimiter = const EmergencyAlertRateLimiter(),
  })  : _caregiverLocal = caregiverLocalDataSource,
        _scheduleLocal = scheduleLocalDataSource,
        _rateLimiter = rateLimiter;

  final CaregiverLocalDataSource _caregiverLocal;
  final AlarmScheduleLocalDataSource _scheduleLocal;
  final EmergencyAlertRateLimiter _rateLimiter;

  @override
  Future<AlarmScheduleConfig> updateScheduleWithAudit({
    required PairedSession? session,
    required AlarmScheduleConfig schedule,
    required DateTime now,
  }) async {
    final verified = PairingRbacGuard.requireVerifiedCaregiver(session);
    final utcNow = now.toUtc();
    final updatedSchedule = schedule.copyWith(
      updatedAt: utcNow,
      updatedByActorId: verified.caregiverId,
    );

    await _scheduleLocal.writeSchedule(updatedSchedule);
    await _appendAuditLog(
      action: 'SCHEDULE_UPDATED',
      actorId: verified.caregiverId,
      timestamp: utcNow,
      summary: 'Daily alarm -> ${updatedSchedule.formattedTime} '
          '(${updatedSchedule.policy.stage1Duration.inMinutes}m/'
          '${updatedSchedule.policy.stage2Duration.inMinutes}m/'
          '${updatedSchedule.policy.stage3Duration.inMinutes}m)',
    );
    return updatedSchedule;
  }

  @override
  Future<List<EmergencyContact>> loadEmergencyContacts({
    required PairedSession? session,
  }) async {
    PairingRbacGuard.requireVerifiedCaregiver(session);
    final models = await _caregiverLocal.readEmergencyContacts();
    return models.map((item) => item.toDomain()).toList(growable: false);
  }

  @override
  Future<EmergencyContact> addEmergencyContact({
    required PairedSession? session,
    required String name,
    required String relationship,
    required String rawPhone,
    String? telegramUsername,
    String? personalMessage,
    required DateTime now,
  }) async {
    final verified = PairingRbacGuard.requireVerifiedCaregiver(session);
    final e164 = PhoneSanitizer.sanitizeToE164(rawPhone);
    if (e164 == null) {
      throw const FormatException('Invalid E.164 phone number');
    }
    final normalizedTelegram =
        PhoneSanitizer.sanitizeTelegramUsername(telegramUsername);
    final trimmedPersonal = personalMessage?.trim();
    final normalizedPersonal =
        trimmedPersonal != null && trimmedPersonal.isNotEmpty
            ? trimmedPersonal.substring(
                0,
                trimmedPersonal.length > 500 ? 500 : trimmedPersonal.length,
              )
            : null;

    final trimmedName = name.trim();
    final trimmedRelation = relationship.trim();
    if (trimmedName.isEmpty) {
      throw const FormatException('Emergency contact name cannot be empty');
    }

    final utcNow = now.toUtc();
    final contact = EmergencyContact(
      id: 'ec_${utcNow.microsecondsSinceEpoch}',
      name: trimmedName,
      relationship: trimmedRelation,
      e164Phone: e164,
      telegramUsername: normalizedTelegram,
      personalMessage: normalizedPersonal,
      updatedAt: utcNow,
      updatedByActorId: verified.caregiverId,
    );

    final existing = await _caregiverLocal.readEmergencyContacts();
    final updated = <EmergencyContactModel>[
      ...existing,
      EmergencyContactModel.fromDomain(contact),
    ];
    await _caregiverLocal.writeEmergencyContacts(updated);

    await _appendAuditLog(
      action: 'EMERGENCY_CONTACT_ADDED',
      actorId: verified.caregiverId,
      timestamp: utcNow,
      summary: '${contact.name} (${contact.maskedPhone})',
    );
    return contact;
  }

  @override
  Future<void> removeEmergencyContact({
    required PairedSession? session,
    required String contactId,
    required DateTime now,
  }) async {
    final verified = PairingRbacGuard.requireVerifiedCaregiver(session);
    final existing = await _caregiverLocal.readEmergencyContacts();
    final target = existing.where((item) => item.id == contactId).firstOrNull;
    final remaining = existing
        .where((item) => item.id != contactId)
        .toList(growable: false);
    await _caregiverLocal.writeEmergencyContacts(remaining);

    await _appendAuditLog(
      action: 'EMERGENCY_CONTACT_REMOVED',
      actorId: verified.caregiverId,
      timestamp: now.toUtc(),
      summary: target == null
          ? contactId
          : '${target.name} (${PhoneSanitizer.maskForDisplay(target.e164Phone)})',
    );
  }

  @override
  Future<List<SecurityAuditLog>> loadAuditLogs({
    required PairedSession? session,
  }) async {
    PairingRbacGuard.requireVerifiedCaregiver(session);
    final models = await _caregiverLocal.readAuditLogs();
    return models.map((item) => item.toDomain()).toList(growable: false);
  }

  @override
  Future<void> recordCheckInHistory(CheckInHistoryEntry entry) async {
    final existing = await _caregiverLocal.readCheckInHistory();
    final updated = <CheckInHistoryEntryModel>[
      CheckInHistoryEntryModel.fromDomain(entry),
      for (final item in existing)
        if (item.cycleId != entry.cycleId) item,
    ];
    await _caregiverLocal.writeCheckInHistory(updated.take(50).toList());
  }

  @override
  Future<List<CheckInHistoryEntry>> loadCheckInHistory({
    required PairedSession? session,
  }) async {
    PairingRbacGuard.requireVerifiedCaregiver(session);
    final models = await _caregiverLocal.readCheckInHistory();
    return models.map((item) => item.toDomain()).toList(growable: false);
  }

  @override
  Future<bool> loadLocationConsent() => _caregiverLocal.readLocationConsent();

  @override
  Future<void> setLocationConsent({
    required PairedSession? session,
    required bool enabled,
    required DateTime now,
  }) async {
    final verified = PairingRbacGuard.requireVerifiedCaregiver(session);
    await _caregiverLocal.writeLocationConsent(enabled);
    await _appendAuditLog(
      action: 'PRIVACY_LOCATION_CONSENT_UPDATED',
      actorId: verified.caregiverId,
      timestamp: now.toUtc(),
      summary: 'Location during escalation -> $enabled',
    );
  }

  @override
  Future<void> recordBiometricLockAudit({
    required PairedSession? session,
    required bool enabled,
    required DateTime now,
  }) async {
    final verified = PairingRbacGuard.requireVerifiedCaregiver(session);
    await _appendAuditLog(
      action: 'BIOMETRIC_LOCK_UPDATED',
      actorId: verified.caregiverId,
      timestamp: now.toUtc(),
      summary: 'Caregiver biometric lock -> $enabled',
    );
  }

  @override
  Future<bool> tryTriggerRateLimitedEmergencyAlert({
    required String cycleId,
    required DateTime now,
  }) async {
    final utcNow = now.toUtc();
    final lastAlertAt = await _caregiverLocal.readLastEmergencyAlertAt();
    if (!_rateLimiter.canTriggerAlert(lastAlertAt: lastAlertAt, now: utcNow)) {
      return false;
    }
    await _caregiverLocal.writeLastEmergencyAlertAt(utcNow);
    await _appendAuditLog(
      action: 'EMERGENCY_ALERT_TRIGGERED',
      actorId: 'alarm_engine',
      timestamp: utcNow,
      summary: 'Cycle $cycleId escalated to paired contacts',
    );
    return true;
  }

  Future<void> _appendAuditLog({
    required String action,
    required String actorId,
    required DateTime timestamp,
    required String summary,
  }) async {
    final existing = await _caregiverLocal.readAuditLogs();
    final entry = SecurityAuditLogModel(
      id: 'audit_${timestamp.microsecondsSinceEpoch}',
      action: action,
      actorId: actorId,
      timestamp: timestamp.toUtc(),
      summary: summary,
    );
    final updated = <SecurityAuditLogModel>[entry, ...existing];
    await _caregiverLocal.writeAuditLogs(updated.take(100).toList());
  }
}
