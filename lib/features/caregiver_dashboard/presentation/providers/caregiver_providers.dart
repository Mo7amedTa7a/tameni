import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tameni/core/utils/core_providers.dart';
import 'package:tameni/features/alarm_engine/domain/entities/alarm_schedule_config.dart';
import 'package:tameni/features/alarm_engine/presentation/providers/alarm_engine_providers.dart';
import 'package:tameni/features/caregiver_dashboard/data/datasources/caregiver_local_data_source.dart';
import 'package:tameni/features/caregiver_dashboard/data/repositories/caregiver_repository_impl.dart';
import 'package:tameni/features/caregiver_dashboard/domain/entities/check_in_history_entry.dart';
import 'package:tameni/features/caregiver_dashboard/domain/entities/emergency_contact.dart';
import 'package:tameni/features/caregiver_dashboard/domain/entities/security_audit_log.dart';
import 'package:tameni/features/caregiver_dashboard/domain/repositories/caregiver_repository.dart';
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

class CaregiverDashboardState {
  const CaregiverDashboardState({
    required this.isAuthorized,
    required this.contacts,
    required this.auditLogs,
    required this.history,
    required this.locationConsent,
  });

  const CaregiverDashboardState.locked()
      : isAuthorized = false,
        contacts = const <EmergencyContact>[],
        auditLogs = const <SecurityAuditLog>[],
        history = const <CheckInHistoryEntry>[],
        locationConsent = false;

  final bool isAuthorized;
  final List<EmergencyContact> contacts;
  final List<SecurityAuditLog> auditLogs;
  final List<CheckInHistoryEntry> history;
  final bool locationConsent;
}

final caregiverDashboardProvider = AsyncNotifierProvider<
    CaregiverDashboardController, CaregiverDashboardState>(
  CaregiverDashboardController.new,
);

/// RBAC-guarded controller for Caregiver Dashboard actions and audit logs.
class CaregiverDashboardController
    extends AsyncNotifier<CaregiverDashboardState> {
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

    return CaregiverDashboardState(
      isAuthorized: true,
      contacts: contacts,
      auditLogs: logs,
      history: history,
      locationConsent: consent,
    );
  }

  Future<void> updateSchedule(AlarmScheduleConfig newSchedule) async {
    final session = ref.read(pairingControllerProvider).valueOrNull?.pairedSession;
    final now = ref.read(clockProvider)();
    final updated = await ref
        .read(caregiverRepositoryProvider)
        .updateScheduleWithAudit(
          session: session,
          schedule: newSchedule,
          now: now,
        );
    await ref.read(alarmEngineProvider.notifier).applyUpdatedSchedule(updated);
    ref.invalidateSelf();
  }

  Future<void> addEmergencyContact({
    required String name,
    required String relationship,
    required String rawPhone,
  }) async {
    final session = ref.read(pairingControllerProvider).valueOrNull?.pairedSession;
    final now = ref.read(clockProvider)();
    await ref.read(caregiverRepositoryProvider).addEmergencyContact(
          session: session,
          name: name,
          relationship: relationship,
          rawPhone: rawPhone,
          now: now,
        );
    ref.invalidateSelf();
  }

  Future<void> removeEmergencyContact(String contactId) async {
    final session = ref.read(pairingControllerProvider).valueOrNull?.pairedSession;
    final now = ref.read(clockProvider)();
    await ref.read(caregiverRepositoryProvider).removeEmergencyContact(
          session: session,
          contactId: contactId,
          now: now,
        );
    ref.invalidateSelf();
  }

  Future<void> setLocationConsent(bool enabled) async {
    final session = ref.read(pairingControllerProvider).valueOrNull?.pairedSession;
    final now = ref.read(clockProvider)();
    await ref.read(caregiverRepositoryProvider).setLocationConsent(
          session: session,
          enabled: enabled,
          now: now,
        );
    ref.invalidateSelf();
  }
}
