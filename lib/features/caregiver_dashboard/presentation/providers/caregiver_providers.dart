import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tameni/core/constants/storage_keys.dart';
import 'package:tameni/core/utils/app_logger.dart';
import 'package:tameni/core/utils/core_providers.dart';
import 'package:tameni/features/alarm_engine/data/models/alarm_schedule_config_model.dart';
import 'package:tameni/features/alarm_engine/domain/entities/alarm_schedule_config.dart';
import 'package:tameni/features/alarm_engine/presentation/providers/alarm_engine_providers.dart';
import 'package:tameni/features/app_gate/presentation/providers/app_gate_providers.dart';
import 'package:tameni/features/caregiver_dashboard/data/datasources/caregiver_local_data_source.dart';
import 'package:tameni/features/caregiver_dashboard/data/models/emergency_contact_model.dart';
import 'package:tameni/features/caregiver_dashboard/data/repositories/caregiver_repository_impl.dart';
import 'package:tameni/features/caregiver_dashboard/data/services/fcm_push_notification_service.dart';
import 'package:tameni/features/caregiver_dashboard/domain/entities/check_in_history_entry.dart';
import 'package:tameni/features/caregiver_dashboard/domain/entities/emergency_contact.dart';
import 'package:tameni/features/caregiver_dashboard/domain/entities/security_audit_log.dart';
import 'package:tameni/features/caregiver_dashboard/domain/repositories/caregiver_repository.dart';
import 'package:tameni/features/caregiver_dashboard/domain/services/push_notification_service.dart';
import 'package:tameni/features/pairing/presentation/providers/pairing_providers.dart';

final caregiverLocalDataSourceProvider =
    Provider<CaregiverLocalDataSource>((ref) {
  return CaregiverLocalDataSource(
    secureStorage: ref.watch(secureStorageProvider),
  );
});

final caregiverRepositoryProvider = Provider<CaregiverRepository>((ref) {
  return CaregiverRepositoryImpl(
    caregiverLocalDataSource: ref.watch(caregiverLocalDataSourceProvider),
    scheduleLocalDataSource: ref.watch(alarmScheduleLocalDataSourceProvider),
  );
});

final pushNotificationServiceProvider = Provider<PushNotificationService>((ref) {
  return FcmPushNotificationService();
});

class CaregiverDashboardState {
  const CaregiverDashboardState({
    required this.isAuthorized,
    required this.contacts,
    required this.auditLogs,
    required this.history,
    required this.locationConsent,
    this.isPushConnected = false,
  });

  const CaregiverDashboardState.locked()
      : isAuthorized = false,
        contacts = const <EmergencyContact>[],
        auditLogs = const <SecurityAuditLog>[],
        history = const <CheckInHistoryEntry>[],
        locationConsent = false,
        isPushConnected = false;

  final bool isAuthorized;
  final List<EmergencyContact> contacts;
  final List<SecurityAuditLog> auditLogs;
  final List<CheckInHistoryEntry> history;
  final bool locationConsent;
  final bool isPushConnected;
}

final caregiverDashboardProvider = AsyncNotifierProvider<
    CaregiverDashboardController, CaregiverDashboardState>(
  CaregiverDashboardController.new,
);

/// RBAC-guarded controller for Caregiver Dashboard actions, remote sync, and audit logs.
class CaregiverDashboardController
    extends AsyncNotifier<CaregiverDashboardState> {
  static const String _logTag = 'CaregiverDashboardCtrl';

  @override
  FutureOr<CaregiverDashboardState> build() async {
    final pairingState = await ref.watch(pairingControllerProvider.future);
    final session = pairingState.pairedSession;
    if (session == null || !session.isVerified) {
      return const CaregiverDashboardState.locked();
    }

    final repo = ref.read(caregiverRepositoryProvider);
    final contacts = await repo.loadEmergencyContacts(session: session);
    final logs = await repo.loadAuditLogs(session: session);
    final history = await repo.loadCheckInHistory(session: session);
    final consent = await repo.loadLocationConsent();
    final existingPushToken = await ref
        .read(secureStorageProvider)
        .read(key: StorageKeys.registeredFcmToken);

    unawaited(_syncAllLocalSettingsToRemote(contacts: contacts, consent: consent));
    unawaited(_registerPushTokenSafely());

    return CaregiverDashboardState(
      isAuthorized: true,
      contacts: contacts,
      auditLogs: logs,
      history: history,
      locationConsent: consent,
      isPushConnected:
          existingPushToken != null && existingPushToken.isNotEmpty,
    );
  }

  Future<void> _registerPushTokenSafely() async {
    try {
      final pushService = ref.read(pushNotificationServiceProvider);
      final token = await pushService.getDeviceToken();
      if (token == null || token.isEmpty) return;

      await ref
          .read(secureStorageProvider)
          .write(key: StorageKeys.registeredFcmToken, value: token);

      final creds = await _readCaregiverCredentials();
      if (creds != null) {
        await ref.read(tameniApiClientProvider).registerCaregiverFcmToken(
              elderId: creds.elderId,
              caregiverToken: creds.token,
              fcmToken: token,
            );
      }

      final current = state.valueOrNull;
      if (current != null && !current.isPushConnected) {
        state = AsyncData(
          CaregiverDashboardState(
            isAuthorized: current.isAuthorized,
            contacts: current.contacts,
            auditLogs: current.auditLogs,
            history: current.history,
            locationConsent: current.locationConsent,
            isPushConnected: true,
          ),
        );
      }
    } catch (error, stackTrace) {
      AppLogger.error(
        _logTag,
        'FCM registration check failed safely',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  Future<void> updateSchedule(AlarmScheduleConfig newSchedule) async {
    final session =
        ref.read(pairingControllerProvider).valueOrNull?.pairedSession;
    final now = ref.read(clockProvider)();
    final updated = await ref
        .read(caregiverRepositoryProvider)
        .updateScheduleWithAudit(
          session: session,
          schedule: newSchedule,
          now: now,
        );
    await ref.read(alarmEngineProvider.notifier).applyUpdatedSchedule(updated);
    unawaited(_pushScheduleRemote(updated));
    ref.invalidateSelf();
  }

  Future<void> addEmergencyContact({
    required String name,
    required String relationship,
    required String rawPhone,
    String? telegramUsername,
    String? personalMessage,
  }) async {
    final session =
        ref.read(pairingControllerProvider).valueOrNull?.pairedSession;
    final now = ref.read(clockProvider)();
    final created = await ref
        .read(caregiverRepositoryProvider)
        .addEmergencyContact(
          session: session,
          name: name,
          relationship: relationship,
          rawPhone: rawPhone,
          telegramUsername: telegramUsername,
          personalMessage: personalMessage,
          now: now,
        );
    unawaited(_pushContactRemote(created));
    ref.invalidateSelf();
  }

  Future<void> removeEmergencyContact(String contactId) async {
    final session =
        ref.read(pairingControllerProvider).valueOrNull?.pairedSession;
    final now = ref.read(clockProvider)();
    await ref.read(caregiverRepositoryProvider).removeEmergencyContact(
          session: session,
          contactId: contactId,
          now: now,
        );
    unawaited(_deleteContactRemote(contactId));
    ref.invalidateSelf();
  }

  Future<void> setLocationConsent(bool enabled) async {
    final session =
        ref.read(pairingControllerProvider).valueOrNull?.pairedSession;
    final now = ref.read(clockProvider)();
    await ref.read(caregiverRepositoryProvider).setLocationConsent(
          session: session,
          enabled: enabled,
          now: now,
        );
    unawaited(_pushLocationConsentRemote(enabled));
    ref.invalidateSelf();
  }

  Future<void> setBiometricLock(bool enabled) async {
    final session =
        ref.read(pairingControllerProvider).valueOrNull?.pairedSession;
    final now = ref.read(clockProvider)();
    await ref.read(caregiverRepositoryProvider).recordBiometricLockAudit(
          session: session,
          enabled: enabled,
          now: now,
        );
    await ref.read(appGateProvider.notifier).setBiometricLockEnabled(enabled);
    ref.invalidateSelf();
  }

  Future<({String elderId, String token})?> _readCaregiverCredentials() async {
    final apiClient = ref.read(tameniApiClientProvider);
    if (!apiClient.isConfigured) return null;

    final store = ref.read(secureStorageProvider);
    final elderId = await store.read(key: StorageKeys.elderDeviceId);
    final token = await store.read(key: StorageKeys.caregiverAuthToken);
    if (elderId == null ||
        elderId.isEmpty ||
        token == null ||
        token.isEmpty) {
      return null;
    }
    return (elderId: elderId, token: token);
  }

  Future<void> _syncAllLocalSettingsToRemote({
    required List<EmergencyContact> contacts,
    required bool consent,
  }) async {
    try {
      final creds = await _readCaregiverCredentials();
      if (creds == null) return;
      final apiClient = ref.read(tameniApiClientProvider);
      final schedule = ref.read(alarmEngineProvider).valueOrNull?.schedule;
      if (schedule != null) {
        await apiClient.syncRemoteSchedule(
          elderId: creds.elderId,
          caregiverToken: creds.token,
          schedule: AlarmScheduleConfigModel.fromDomain(schedule),
        );
      }
      await apiClient.syncRemoteLocationConsent(
        elderId: creds.elderId,
        caregiverToken: creds.token,
        enabled: consent,
      );
      for (final contact in contacts) {
        await apiClient.addRemoteEmergencyContact(
          elderId: creds.elderId,
          caregiverToken: creds.token,
          contact: EmergencyContactModel.fromDomain(contact),
        );
      }
    } catch (error, stackTrace) {
      AppLogger.error(
        _logTag,
        'Background caregiver sync failed safely',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  Future<void> _pushScheduleRemote(AlarmScheduleConfig schedule) async {
    final creds = await _readCaregiverCredentials();
    if (creds == null) return;
    await ref.read(tameniApiClientProvider).syncRemoteSchedule(
          elderId: creds.elderId,
          caregiverToken: creds.token,
          schedule: AlarmScheduleConfigModel.fromDomain(schedule),
        );
  }

  Future<void> _pushContactRemote(EmergencyContact contact) async {
    final creds = await _readCaregiverCredentials();
    if (creds == null) return;
    await ref.read(tameniApiClientProvider).addRemoteEmergencyContact(
          elderId: creds.elderId,
          caregiverToken: creds.token,
          contact: EmergencyContactModel.fromDomain(contact),
        );
  }

  Future<void> _deleteContactRemote(String contactId) async {
    final creds = await _readCaregiverCredentials();
    if (creds == null) return;
    await ref.read(tameniApiClientProvider).deleteRemoteEmergencyContact(
          elderId: creds.elderId,
          caregiverToken: creds.token,
          contactId: contactId,
        );
  }

  Future<void> _pushLocationConsentRemote(bool enabled) async {
    final creds = await _readCaregiverCredentials();
    if (creds == null) return;
    await ref.read(tameniApiClientProvider).syncRemoteLocationConsent(
          elderId: creds.elderId,
          caregiverToken: creds.token,
          enabled: enabled,
        );
  }
}
