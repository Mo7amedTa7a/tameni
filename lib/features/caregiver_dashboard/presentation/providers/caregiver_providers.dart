import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tameni/core/constants/storage_keys.dart';
import 'package:tameni/core/utils/app_logger.dart';
import 'package:tameni/core/utils/core_providers.dart';
import 'package:tameni/features/alarm_engine/data/models/alarm_schedule_config_model.dart';
import 'package:tameni/features/alarm_engine/domain/entities/alarm_schedule_config.dart';
import 'package:tameni/features/alarm_engine/domain/entities/device_heartbeat.dart';
import 'package:tameni/features/alarm_engine/domain/entities/escalation_stage.dart';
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

/// Live remote Elder snapshot pulled from MongoDB (`GET /api/v1/elders/:elderId/dashboard`).
class RemoteElderDashboardSnapshot {
  const RemoteElderDashboardSnapshot({
    required this.elderId,
    required this.deviceName,
    this.nationalIdMasked,
    required this.currentStage,
    this.heartbeat,
    this.schedule,
    required this.locationConsentEnabled,
    required this.contacts,
    required this.history,
    required this.auditLogs,
    this.hasActiveSos = false,
    this.activeSosStartedAt,
    required this.lastSyncedAt,
  });

  factory RemoteElderDashboardSnapshot.fromJson(
    Map<String, dynamic> json, {
    required DateTime syncedAt,
  }) {
    final recentCycles =
        (json['recentCycles'] as List<dynamic>? ?? const <dynamic>[])
            .whereType<Map<String, dynamic>>()
            .toList(growable: false);

    final latestStage = recentCycles.isNotEmpty
        ? EscalationStage.fromCode(
            recentCycles.first['currentStage'] as String? ?? 'IDLE',
          )
        : EscalationStage.idle;

    DeviceHeartbeat? heartbeat;
    final rawHb = json['latestHeartbeat'];
    if (rawHb is Map<String, dynamic> && rawHb['batteryPercent'] is num) {
      heartbeat = DeviceHeartbeat(
        batteryPercent: (rawHb['batteryPercent'] as num).toInt().clamp(0, 100),
        isOnline: rawHb['isOnline'] != false,
        recordedAt: rawHb['recordedAt'] is String
            ? DateTime.parse(rawHb['recordedAt'] as String).toUtc()
            : syncedAt,
      );
    }

    AlarmScheduleConfig? schedule;
    final rawSchedule = json['schedule'];
    if (rawSchedule is Map<String, dynamic>) {
      try {
        schedule = AlarmScheduleConfigModel.fromJson(rawSchedule).toDomain();
      } catch (_) {
        schedule = null;
      }
    }

    final rawContacts =
        (json['emergencyContacts'] as List<dynamic>? ?? const <dynamic>[])
            .whereType<Map<String, dynamic>>();
    final contacts = rawContacts.map((c) {
      final masked = (c['maskedPhone'] as String? ?? '+20******0000').trim();
      return EmergencyContact(
        id: (c['id'] as String? ?? '').trim(),
        name: (c['name'] as String? ?? '').trim(),
        relationship: (c['relationship'] as String? ?? '').trim(),
        e164Phone: masked,
        telegramUsername: c['telegramUsername'] as String?,
        personalMessage: c['hasPersonalMessage'] == true ? 'saved' : null,
        updatedAt: c['updatedAt'] is String
            ? DateTime.parse(c['updatedAt'] as String).toUtc()
            : syncedAt,
        updatedByActorId: (c['updatedByActorId'] as String? ?? 'caregiver'),
      );
    }).toList(growable: false);

    final history = recentCycles.map((c) {
      final tsRaw =
          (c['acknowledgedAt'] ?? c['stageEnteredAt'] ?? c['scheduledAt'])
              as String?;
      return CheckInHistoryEntry(
        cycleId: (c['cycleId'] as String? ?? 'cycle').trim(),
        finalStage: EscalationStage.fromCode(
          c['currentStage'] as String? ?? 'IDLE',
        ),
        timestamp: tsRaw != null ? DateTime.parse(tsRaw).toUtc() : syncedAt,
        isSynced: true,
      );
    }).toList(growable: false);

    final rawAudit =
        (json['auditLogs'] as List<dynamic>? ?? const <dynamic>[])
            .whereType<Map<String, dynamic>>();
    final auditLogs = rawAudit.map((a) {
      return SecurityAuditLog(
        id: (a['_id']?.toString() ??
                'audit_${syncedAt.millisecondsSinceEpoch}')
            .trim(),
        action: (a['action'] as String? ?? 'EVENT').trim(),
        actorId: (a['actorId'] as String? ?? 'system').trim(),
        summary: (a['summary'] as String? ?? '').trim(),
        timestamp: a['timestamp'] is String
            ? DateTime.parse(a['timestamp'] as String).toUtc()
            : syncedAt,
      );
    }).toList(growable: false);

    final rawSos = json['activeSos'];
    final hasActiveSos = rawSos is Map<String, dynamic>;
    final activeSosStartedAt =
        hasActiveSos && rawSos['startedAt'] is String
            ? DateTime.parse(rawSos['startedAt'] as String).toUtc()
            : null;

    return RemoteElderDashboardSnapshot(
      elderId: (json['elderId'] as String? ?? '').trim(),
      deviceName: (json['deviceName'] as String? ?? 'هاتف كبير السن').trim(),
      nationalIdMasked: json['nationalIdMasked'] as String?,
      currentStage: latestStage,
      heartbeat: heartbeat,
      schedule: schedule,
      locationConsentEnabled: json['locationConsentEnabled'] == true,
      contacts: contacts,
      history: history,
      auditLogs: auditLogs,
      hasActiveSos: hasActiveSos,
      activeSosStartedAt: activeSosStartedAt,
      lastSyncedAt: syncedAt,
    );
  }

  final String elderId;
  final String deviceName;
  final String? nationalIdMasked;
  final EscalationStage currentStage;
  final DeviceHeartbeat? heartbeat;
  final AlarmScheduleConfig? schedule;
  final bool locationConsentEnabled;
  final List<EmergencyContact> contacts;
  final List<CheckInHistoryEntry> history;
  final List<SecurityAuditLog> auditLogs;
  final bool hasActiveSos;
  final DateTime? activeSosStartedAt;
  final DateTime lastSyncedAt;
}

class CaregiverDashboardState {
  const CaregiverDashboardState({
    required this.isAuthorized,
    required this.contacts,
    required this.auditLogs,
    required this.history,
    required this.locationConsent,
    this.isPushConnected = false,
    this.remoteSnapshot,
    this.isMonitoringRemoteElder = false,
  });

  const CaregiverDashboardState.locked()
      : isAuthorized = false,
        contacts = const <EmergencyContact>[],
        auditLogs = const <SecurityAuditLog>[],
        history = const <CheckInHistoryEntry>[],
        locationConsent = false,
        isPushConnected = false,
        remoteSnapshot = null,
        isMonitoringRemoteElder = false;

  final bool isAuthorized;
  final List<EmergencyContact> contacts;
  final List<SecurityAuditLog> auditLogs;
  final List<CheckInHistoryEntry> history;
  final bool locationConsent;
  final bool isPushConnected;
  final RemoteElderDashboardSnapshot? remoteSnapshot;
  final bool isMonitoringRemoteElder;

  CaregiverDashboardState copyWith({
    bool? isAuthorized,
    List<EmergencyContact>? contacts,
    List<SecurityAuditLog>? auditLogs,
    List<CheckInHistoryEntry>? history,
    bool? locationConsent,
    bool? isPushConnected,
    RemoteElderDashboardSnapshot? remoteSnapshot,
    bool? isMonitoringRemoteElder,
  }) {
    return CaregiverDashboardState(
      isAuthorized: isAuthorized ?? this.isAuthorized,
      contacts: contacts ?? this.contacts,
      auditLogs: auditLogs ?? this.auditLogs,
      history: history ?? this.history,
      locationConsent: locationConsent ?? this.locationConsent,
      isPushConnected: isPushConnected ?? this.isPushConnected,
      remoteSnapshot: remoteSnapshot ?? this.remoteSnapshot,
      isMonitoringRemoteElder:
          isMonitoringRemoteElder ?? this.isMonitoringRemoteElder,
    );
  }
}

final caregiverDashboardProvider = AsyncNotifierProvider<
    CaregiverDashboardController, CaregiverDashboardState>(
  CaregiverDashboardController.new,
);

/// RBAC-guarded controller for Caregiver Dashboard actions, live 2-phone pull, remote sync, and audit logs.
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
    final store = ref.read(secureStorageProvider);
    var contacts = await repo.loadEmergencyContacts(session: session);
    var logs = await repo.loadAuditLogs(session: session);
    var history = await repo.loadCheckInHistory(session: session);
    var consent = await repo.loadLocationConsent();
    final existingPushToken =
        await store.read(key: StorageKeys.registeredFcmToken);

    final creds = await _readCaregiverCredentials();
    final ownElderId = await store.read(key: StorageKeys.elderDeviceId);
    final isMonitoringRemote =
        creds != null && (ownElderId == null || creds.elderId != ownElderId);

    RemoteElderDashboardSnapshot? remoteSnapshot;
    if (creds != null) {
      remoteSnapshot = await _fetchRemoteSnapshot(creds);
      if (remoteSnapshot != null) {
        consent = remoteSnapshot.locationConsentEnabled;
        if (remoteSnapshot.contacts.isNotEmpty || isMonitoringRemote) {
          contacts = remoteSnapshot.contacts;
        }
        if (remoteSnapshot.history.isNotEmpty || isMonitoringRemote) {
          history = remoteSnapshot.history;
        }
        if (remoteSnapshot.auditLogs.isNotEmpty || isMonitoringRemote) {
          logs = remoteSnapshot.auditLogs;
        }
      }
    }

    unawaited(_registerPushTokenSafely());

    return CaregiverDashboardState(
      isAuthorized: true,
      contacts: contacts,
      auditLogs: logs,
      history: history,
      locationConsent: consent,
      isPushConnected:
          existingPushToken != null && existingPushToken.isNotEmpty,
      remoteSnapshot: remoteSnapshot,
      isMonitoringRemoteElder: isMonitoringRemote,
    );
  }

  /// Pulls live updates from the paired Elder's MongoDB state without flickering the UI.
  Future<void> refreshRemoteDashboard() async {
    final current = state.valueOrNull;
    if (current == null || !current.isAuthorized) return;

    final creds = await _readCaregiverCredentials();
    if (creds == null) return;

    final remoteSnapshot = await _fetchRemoteSnapshot(creds);
    if (remoteSnapshot == null) return;

    state = AsyncData(
      current.copyWith(
        remoteSnapshot: remoteSnapshot,
        locationConsent: remoteSnapshot.locationConsentEnabled,
        contacts: (remoteSnapshot.contacts.isNotEmpty ||
                current.isMonitoringRemoteElder)
            ? remoteSnapshot.contacts
            : current.contacts,
        history: (remoteSnapshot.history.isNotEmpty ||
                current.isMonitoringRemoteElder)
            ? remoteSnapshot.history
            : current.history,
        auditLogs: (remoteSnapshot.auditLogs.isNotEmpty ||
                current.isMonitoringRemoteElder)
            ? remoteSnapshot.auditLogs
            : current.auditLogs,
      ),
    );
  }

  Future<RemoteElderDashboardSnapshot?> _fetchRemoteSnapshot(
    ({String elderId, String token}) creds,
  ) async {
    final raw = await ref
        .read(tameniApiClientProvider)
        .fetchRemoteCaregiverDashboard(
          elderId: creds.elderId,
          caregiverToken: creds.token,
        );
    if (raw == null) return null;
    return RemoteElderDashboardSnapshot.fromJson(
      raw,
      syncedAt: ref.read(clockProvider)().toUtc(),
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
        state = AsyncData(current.copyWith(isPushConnected: true));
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

    final isRemoteOnly = state.valueOrNull?.isMonitoringRemoteElder ?? false;
    if (!isRemoteOnly) {
      await ref.read(alarmEngineProvider.notifier).applyUpdatedSchedule(updated);
    }

    await _pushScheduleRemote(updated);
    await refreshRemoteDashboard();
    if (!isRemoteOnly) {
      ref.invalidateSelf();
    }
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
    await _pushContactRemote(created);
    await refreshRemoteDashboard();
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
    await _deleteContactRemote(contactId);
    await refreshRemoteDashboard();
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
    await _pushLocationConsentRemote(enabled);
    await refreshRemoteDashboard();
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
    final elderId = (await store.read(key: StorageKeys.pairedElderId)) ??
        (await store.read(key: StorageKeys.elderDeviceId));
    final token = await store.read(key: StorageKeys.caregiverAuthToken);
    if (elderId == null ||
        elderId.isEmpty ||
        token == null ||
        token.isEmpty) {
      return null;
    }
    return (elderId: elderId, token: token);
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
