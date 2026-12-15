import 'dart:convert';
import 'package:tameni/core/constants/storage_keys.dart';
import 'package:tameni/core/utils/app_logger.dart';
import 'package:tameni/core/utils/secure_storage_service.dart';
import 'package:tameni/features/caregiver_dashboard/data/models/check_in_history_entry_model.dart';
import 'package:tameni/features/caregiver_dashboard/data/models/emergency_contact_model.dart';
import 'package:tameni/features/caregiver_dashboard/data/models/security_audit_log_model.dart';

/// Encrypted local storage for emergency contacts, audit logs, and privacy flags.
class CaregiverLocalDataSource {
  CaregiverLocalDataSource({required SecureKeyValueStore secureStorage})
      : _secureStorage = secureStorage;

  static const String _logTag = 'CaregiverLocalData';
  final SecureKeyValueStore _secureStorage;

  Future<List<EmergencyContactModel>> readEmergencyContacts() async {
    return _readModelList<EmergencyContactModel>(
      StorageKeys.emergencyContacts,
      EmergencyContactModel.fromJson,
    );
  }

  Future<void> writeEmergencyContacts(
    List<EmergencyContactModel> contacts,
  ) async {
    await _writeModelList(
      StorageKeys.emergencyContacts,
      contacts.map((item) => item.toJson()).toList(growable: false),
    );
  }

  Future<List<SecurityAuditLogModel>> readAuditLogs() async {
    return _readModelList<SecurityAuditLogModel>(
      StorageKeys.securityAuditLogs,
      SecurityAuditLogModel.fromJson,
    );
  }

  Future<void> writeAuditLogs(List<SecurityAuditLogModel> logs) async {
    await _writeModelList(
      StorageKeys.securityAuditLogs,
      logs.map((item) => item.toJson()).toList(growable: false),
    );
  }

  Future<List<CheckInHistoryEntryModel>> readCheckInHistory() async {
    return _readModelList<CheckInHistoryEntryModel>(
      StorageKeys.checkInHistoryLogs,
      CheckInHistoryEntryModel.fromJson,
    );
  }

  Future<void> writeCheckInHistory(
    List<CheckInHistoryEntryModel> entries,
  ) async {
    await _writeModelList(
      StorageKeys.checkInHistoryLogs,
      entries.map((item) => item.toJson()).toList(growable: false),
    );
  }

  Future<bool> readLocationConsent() async {
    try {
      final raw =
          await _secureStorage.read(key: StorageKeys.locationConsentEnabled);
      return raw == 'true';
    } catch (error, stackTrace) {
      AppLogger.error(
        _logTag,
        'Failed to read location consent flag',
        error: error,
        stackTrace: stackTrace,
      );
      return false;
    }
  }

  Future<void> writeLocationConsent(bool enabled) async {
    await _secureStorage.write(
      key: StorageKeys.locationConsentEnabled,
      value: enabled ? 'true' : 'false',
    );
  }

  Future<DateTime?> readLastEmergencyAlertAt() async {
    try {
      final raw =
          await _secureStorage.read(key: StorageKeys.lastEmergencyAlertAt);
      if (raw == null || raw.trim().isEmpty) return null;
      return DateTime.parse(raw).toUtc();
    } catch (error, stackTrace) {
      AppLogger.error(
        _logTag,
        'Failed to read last emergency alert timestamp',
        error: error,
        stackTrace: stackTrace,
      );
      return null;
    }
  }

  Future<void> writeLastEmergencyAlertAt(DateTime timestamp) async {
    await _secureStorage.write(
      key: StorageKeys.lastEmergencyAlertAt,
      value: timestamp.toUtc().toIso8601String(),
    );
  }

  Future<List<T>> _readModelList<T>(
    String key,
    T Function(Map<String, dynamic> json) fromJson,
  ) async {
    try {
      final raw = await _secureStorage.read(key: key);
      if (raw == null || raw.trim().isEmpty) {
        return <T>[];
      }
      final decoded = jsonDecode(raw);
      if (decoded is! List) {
        return <T>[];
      }
      return <T>[
        for (final item in decoded)
          if (item is Map) fromJson(Map<String, dynamic>.from(item)),
      ];
    } catch (error, stackTrace) {
      AppLogger.error(
        _logTag,
        'Failed to read encrypted list for key "$key"',
        error: error,
        stackTrace: stackTrace,
      );
      return <T>[];
    }
  }

  Future<void> _writeModelList(
    String key,
    List<Map<String, dynamic>> payload,
  ) async {
    await _secureStorage.write(key: key, value: jsonEncode(payload));
  }
}
