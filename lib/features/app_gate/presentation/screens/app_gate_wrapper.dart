import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tameni/features/alarm_engine/presentation/providers/alarm_engine_providers.dart';
import 'package:tameni/features/app_gate/presentation/providers/app_gate_providers.dart';
import 'package:tameni/features/app_gate/presentation/screens/app_status_screen.dart';
import 'package:tameni/features/app_gate/presentation/screens/biometric_lock_screen.dart';
import 'package:tameni/features/app_gate/presentation/screens/clock_warning_screen.dart';
import 'package:tameni/features/caregiver_dashboard/presentation/screens/caregiver_dashboard_screen.dart';
import 'package:tameni/features/elder_home/presentation/screens/elder_home_screen.dart';
import 'package:tameni/features/pairing/domain/entities/app_mode.dart';
import 'package:tameni/features/pairing/presentation/providers/pairing_providers.dart';

/// Top-level startup & security gate prioritizing live Elder alarms over every gate.
class AppGateWrapper extends ConsumerWidget {
  const AppGateWrapper({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pairingState = ref.watch(pairingControllerProvider).valueOrNull;
    final activeMode = pairingState?.appMode ?? AppMode.elder;
    final isCaregiverVerified = pairingState?.isCaregiverVerified ?? false;

    // Senior safety rule: an active alarm wake screen in Elder Mode is NEVER blocked.
    final activeStage =
        ref.watch(alarmEngineProvider).valueOrNull?.cycle.currentStage;
    if (activeMode == AppMode.elder &&
        activeStage != null &&
        activeStage.requiresFullScreenWake) {
      return const ElderHomeScreen();
    }

    final gateState =
        ref.watch(appGateProvider).valueOrNull ?? const AppGateState.initial();

    if (gateState.shouldShowStatusGate) {
      return AppStatusScreen(
        status: gateState.appStatus,
        onRetry: () {
          ref.read(appGateProvider.notifier).recheckStartupGates();
        },
        onContinueOffline: () {
          ref.read(appGateProvider.notifier).bypassStatusForOfflineElder();
        },
      );
    }

    if (gateState.shouldShowClockWarning) {
      return ClockWarningScreen(
        driftMinutes: gateState.clockDrift.driftMinutes,
        onRecheck: () {
          ref.read(appGateProvider.notifier).recheckStartupGates();
        },
        onContinueAnyway: () {
          ref.read(appGateProvider.notifier).dismissClockWarning();
        },
      );
    }

    if (activeMode == AppMode.caregiver &&
        isCaregiverVerified &&
        gateState.requiresCaregiverBiometricChallenge) {
      return BiometricLockScreen(
        onAuthenticate: (reason) {
          return ref
              .read(appGateProvider.notifier)
              .unlockCaregiverWithBiometrics(localizedReason: reason);
        },
        onReturnToElderMode: () {
          ref
              .read(pairingControllerProvider.notifier)
              .switchMode(AppMode.elder);
        },
      );
    }

    return activeMode == AppMode.caregiver
        ? const CaregiverDashboardScreen()
        : const ElderHomeScreen();
  }
}
