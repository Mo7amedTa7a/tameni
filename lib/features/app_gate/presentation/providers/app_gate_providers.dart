import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tameni/core/constants/storage_keys.dart';
import 'package:tameni/core/utils/app_logger.dart';
import 'package:tameni/core/utils/core_providers.dart';
import 'package:tameni/features/alarm_engine/presentation/providers/alarm_engine_providers.dart';
import 'package:tameni/features/app_gate/data/datasources/app_gate_local_data_source.dart';
import 'package:tameni/features/app_gate/data/services/app_info_service.dart';
import 'package:tameni/features/app_gate/data/services/clock_drift_service.dart';
import 'package:tameni/features/app_gate/data/services/local_auth_biometric_service.dart';
import 'package:tameni/features/app_gate/domain/entities/app_status_info.dart';
import 'package:tameni/features/app_gate/domain/entities/clock_drift_status.dart';
import 'package:tameni/features/app_gate/domain/services/biometric_auth_service.dart';
import 'package:tameni/features/pairing/domain/entities/app_mode.dart';
import 'package:tameni/features/pairing/presentation/providers/pairing_providers.dart';

final appGateLocalDataSourceProvider = Provider<AppGateLocalDataSource>((ref) {
  return AppGateLocalDataSource(
    secureStorage: ref.watch(secureStorageProvider),
  );
});

final biometricAuthServiceProvider = Provider<BiometricAuthService>((ref) {
  return LocalAuthBiometricService();
});

final clockDriftServiceProvider = Provider<ClockDriftService>((ref) {
  return ClockDriftService(
    apiClient: ref.watch(tameniApiClientProvider),
    nowProvider: ref.watch(clockProvider),
  );
});

final appInfoServiceProvider = Provider<AppInfoService>((ref) {
  return AppInfoService(
    apiClient: ref.watch(tameniApiClientProvider),
  );
});

/// Combined startup gate state (clock drift, maintenance/update, caregiver biometric lock).
class AppGateState {
  const AppGateState({
    required this.clockDrift,
    required this.clockWarningDismissed,
    required this.appStatus,
    required this.statusBypassedOffline,
    required this.biometricLockEnabled,
    required this.biometricHardwareAvailable,
    required this.isCaregiverBiometricUnlocked,
    this.isAccountBlocked = false,
    this.blockedReason = '',
  });

  const AppGateState.initial()
      : clockDrift = const ClockDriftStatus.unchecked(),
        clockWarningDismissed = false,
        appStatus = const AppStatusInfo.operational(),
        statusBypassedOffline = false,
        biometricLockEnabled = false,
        biometricHardwareAvailable = false,
        isCaregiverBiometricUnlocked = false,
        isAccountBlocked = false,
        blockedReason = '';

  final ClockDriftStatus clockDrift;
  final bool clockWarningDismissed;
  final AppStatusInfo appStatus;
  final bool statusBypassedOffline;
  final bool biometricLockEnabled;
  final bool biometricHardwareAvailable;
  final bool isCaregiverBiometricUnlocked;
  final bool isAccountBlocked;
  final String blockedReason;

  bool get shouldShowStatusGate =>
      (appStatus.isMaintenanceMode || appStatus.requiresUpdate) &&
      !statusBypassedOffline;

  bool get shouldShowClockWarning =>
      clockDrift.hasDrift && !clockWarningDismissed;

  bool get requiresCaregiverBiometricChallenge =>
      biometricLockEnabled && !isCaregiverBiometricUnlocked;

  AppGateState copyWith({
    ClockDriftStatus? clockDrift,
    bool? clockWarningDismissed,
    AppStatusInfo? appStatus,
    bool? statusBypassedOffline,
    bool? biometricLockEnabled,
    bool? biometricHardwareAvailable,
    bool? isCaregiverBiometricUnlocked,
    bool? isAccountBlocked,
    String? blockedReason,
  }) {
    return AppGateState(
      clockDrift: clockDrift ?? this.clockDrift,
      clockWarningDismissed:
          clockWarningDismissed ?? this.clockWarningDismissed,
      appStatus: appStatus ?? this.appStatus,
      statusBypassedOffline:
          statusBypassedOffline ?? this.statusBypassedOffline,
      biometricLockEnabled: biometricLockEnabled ?? this.biometricLockEnabled,
      biometricHardwareAvailable:
          biometricHardwareAvailable ?? this.biometricHardwareAvailable,
      isCaregiverBiometricUnlocked:
          isCaregiverBiometricUnlocked ?? this.isCaregiverBiometricUnlocked,
      isAccountBlocked: isAccountBlocked ?? this.isAccountBlocked,
      blockedReason: blockedReason ?? this.blockedReason,
    );
  }
}

final appGateProvider =
    AsyncNotifierProvider<AppGateController, AppGateState>(
  AppGateController.new,
);

/// Coordinates clock accuracy checks, remote maintenance/version status, and caregiver biometrics.
class AppGateController extends AsyncNotifier<AppGateState> {
  static const String _logTag = 'AppGateController';

  @override
  FutureOr<AppGateState> build() async {
    ref.listen<AsyncValue<PairingState>>(pairingControllerProvider, (prev, next) {
      final previousMode = prev?.valueOrNull?.appMode;
      final nextMode = next.valueOrNull?.appMode;
      if (previousMode == AppMode.caregiver && nextMode == AppMode.elder) {
        lockCaregiverSession();
      }
    });

    return _evaluateAllGates();
  }

  Future<AppGateState> _evaluateAllGates({
    bool preserveUnlocked = false,
  }) async {
    final localData = ref.read(appGateLocalDataSourceProvider);
    final bioService = ref.read(biometricAuthServiceProvider);
    final clockService = ref.read(clockDriftServiceProvider);
    final infoService = ref.read(appInfoServiceProvider);

    final results = await Future.wait<Object>(<Future<Object>>[
      localData.readBiometricLockEnabled(),
      bioService.isBiometricAvailable(),
      clockService.checkClockDrift(),
      infoService.checkAppStatus(),
    ]);

    final bioEnabled = results[0] as bool;
    final bioAvailable = results[1] as bool;
    final clockDrift = results[2] as ClockDriftStatus;
    final appStatus = results[3] as AppStatusInfo;
    final blockedReason = await ref
        .read(secureStorageProvider)
        .read(key: StorageKeys.accountBlockedReason);

    return AppGateState(
      clockDrift: clockDrift,
      clockWarningDismissed: false,
      appStatus: appStatus,
      statusBypassedOffline: false,
      biometricLockEnabled: bioEnabled,
      biometricHardwareAvailable: bioAvailable,
      isCaregiverBiometricUnlocked: preserveUnlocked
          ? (state.valueOrNull?.isCaregiverBiometricUnlocked ?? false)
          : false,
      isAccountBlocked: blockedReason != null && blockedReason.isNotEmpty,
      blockedReason: blockedReason ?? '',
    );
  }

  Future<void> setAccountBlocked(String reason) async {
    final normalized = reason.trim().isEmpty ? 'ACCOUNT_BLOCKED' : reason.trim();
    await ref.read(secureStorageProvider).write(
          key: StorageKeys.accountBlockedReason,
          value: normalized,
        );
    final current = state.valueOrNull ?? const AppGateState.initial();
    state = AsyncData(
      current.copyWith(isAccountBlocked: true, blockedReason: normalized),
    );
  }

  Future<void> clearAccountBlocked() async {
    await ref
        .read(secureStorageProvider)
        .delete(key: StorageKeys.accountBlockedReason);
    final current = state.valueOrNull;
    if (current == null) return;
    state = AsyncData(
      current.copyWith(isAccountBlocked: false, blockedReason: ''),
    );
  }

  Future<void> recheckStartupGates() async {
    state = await AsyncValue.guard(
      () => _evaluateAllGates(preserveUnlocked: true),
    );
  }

  void dismissClockWarning() {
    final current = state.valueOrNull;
    if (current == null) return;
    state = AsyncData(current.copyWith(clockWarningDismissed: true));
  }

  void bypassStatusForOfflineElder() {
    final current = state.valueOrNull;
    if (current == null) return;
    state = AsyncData(current.copyWith(statusBypassedOffline: true));
  }

  Future<void> setBiometricLockEnabled(bool enabled) async {
    final current = state.valueOrNull ?? const AppGateState.initial();
    await ref
        .read(appGateLocalDataSourceProvider)
        .writeBiometricLockEnabled(enabled);

    state = AsyncData(
      current.copyWith(
        biometricLockEnabled: enabled,
        isCaregiverBiometricUnlocked: true,
      ),
    );

    unawaited(_syncBiometricSettingRemote(enabled));
  }

  Future<bool> unlockCaregiverWithBiometrics({
    required String localizedReason,
  }) async {
    final current = state.valueOrNull;
    if (current == null) return false;

    final verified = await ref
        .read(biometricAuthServiceProvider)
        .authenticate(localizedReason: localizedReason);
    if (verified) {
      state = AsyncData(current.copyWith(isCaregiverBiometricUnlocked: true));
    }
    return verified;
  }

  void lockCaregiverSession() {
    final current = state.valueOrNull;
    if (current == null || !current.isCaregiverBiometricUnlocked) return;
    state = AsyncData(current.copyWith(isCaregiverBiometricUnlocked: false));
  }

  Future<void> _syncBiometricSettingRemote(bool enabled) async {
    try {
      final apiClient = ref.read(tameniApiClientProvider);
      if (!apiClient.isConfigured) return;

      final store = ref.read(secureStorageProvider);
      final elderId = (await store.read(key: StorageKeys.pairedElderId)) ??
          (await store.read(key: StorageKeys.elderDeviceId));
      final token = await store.read(key: StorageKeys.caregiverAuthToken);
      if (elderId == null ||
          elderId.isEmpty ||
          token == null ||
          token.isEmpty) {
        return;
      }

      await apiClient.syncRemoteBiometricLock(
        elderId: elderId,
        caregiverToken: token,
        enabled: enabled,
      );
    } catch (error, stackTrace) {
      AppLogger.error(
        _logTag,
        'Failed syncing biometric lock state in background',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }
}
