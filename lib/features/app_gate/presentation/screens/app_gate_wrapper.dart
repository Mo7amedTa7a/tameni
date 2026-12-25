import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tameni/features/account/presentation/providers/account_providers.dart';
import 'package:tameni/features/alarm_engine/presentation/providers/alarm_engine_providers.dart';
import 'package:tameni/features/alarm_engine/presentation/screens/full_screen_alarm_wake_screen.dart';
import 'package:tameni/features/app_gate/presentation/providers/app_gate_providers.dart';
import 'package:tameni/features/app_gate/presentation/screens/app_status_screen.dart';
import 'package:tameni/features/app_gate/presentation/screens/biometric_lock_screen.dart';
import 'package:tameni/features/app_gate/presentation/screens/blocked_screen.dart';
import 'package:tameni/features/app_gate/presentation/screens/clock_warning_screen.dart';
import 'package:tameni/features/caregiver_dashboard/presentation/providers/caregiver_providers.dart';
import 'package:tameni/features/caregiver_dashboard/presentation/screens/caregiver_dashboard_screen.dart';
import 'package:tameni/features/elder_home/presentation/screens/elder_home_screen.dart';
import 'package:tameni/features/pairing/domain/entities/app_mode.dart';
import 'package:tameni/features/pairing/presentation/providers/pairing_providers.dart';
import 'package:tameni/features/sos/data/services/native_safety_bridge.dart';
import 'package:tameni/features/sos/presentation/providers/sos_providers.dart';
import 'package:tameni/features/sos/presentation/widgets/sos_countdown_sheet.dart';
import 'package:tameni/l10n/app_localizations.dart';

/// Top-level startup & security gate prioritizing live alarms and handling Android widget intents.
class AppGateWrapper extends ConsumerStatefulWidget {
  const AppGateWrapper({super.key});

  @override
  ConsumerState<AppGateWrapper> createState() => _AppGateWrapperState();
}

class _AppGateWrapperState extends ConsumerState<AppGateWrapper>
    with WidgetsBindingObserver {
  final NativeSafetyBridge _nativeBridge = NativeSafetyBridge();
  Timer? _foregroundAlarmSyncTimer;
  bool _handlingAction = false;
  String? _dismissedCaregiverWakeCycleId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _nativeBridge.listenForActions(_handleNativeAction);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_consumeInitialAction());
    });
    // Check every 2 seconds while foregrounded so scheduled alarms ring right on `:00`.
    _foregroundAlarmSyncTimer = Timer.periodic(
      const Duration(seconds: 2),
      (_) {
        if (!mounted) return;
        unawaited(
          ref.read(alarmEngineProvider.notifier).reconcileForegroundState(),
        );
      },
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      unawaited(
        ref.read(alarmEngineProvider.notifier).reconcileForegroundState(),
      );
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _foregroundAlarmSyncTimer?.cancel();
    _foregroundAlarmSyncTimer = null;
    _nativeBridge.clearActionListener();
    super.dispose();
  }

  Future<void> _consumeInitialAction() async {
    final action = await _nativeBridge.consumeInitialWidgetAction();
    if (action != null && mounted) {
      await _handleNativeAction(action);
    }
  }

  Future<void> _handleNativeAction(String action) async {
    if (!mounted || _handlingAction) return;
    _handlingAction = true;
    try {
      final l10n = AppLocalizations.of(context);
      if (action == 'quick_checkin') {
        final engine = ref.read(alarmEngineProvider).valueOrNull;
        final notifier = ref.read(alarmEngineProvider.notifier);
        if (engine != null && engine.cycle.currentStage.canBeAcknowledged) {
          await notifier.confirmSafeFromAlarm();
        } else {
          await notifier.confirmSafeProactively();
        }
        if (mounted) {
          ScaffoldMessenger.maybeOf(context)?.showSnackBar(
            SnackBar(content: Text(l10n.elderCheckInConfirmedSnackbar)),
          );
        }
      } else if (action == 'quick_sos') {
        final confirmed = await SosCountdownSheet.show(context);
        if (!confirmed || !mounted) return;
        final outcome = await ref
            .read(sosControllerProvider.notifier)
            .triggerInstantSos(source: 'widget');
        if (mounted && outcome == SosTriggerOutcome.quotaExceeded) {
          ScaffoldMessenger.maybeOf(context)?.showSnackBar(
            SnackBar(content: Text(l10n.sosQuotaExceededMsg)),
          );
        }
      }
    } finally {
      _handlingAction = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final pairingState = ref.watch(pairingControllerProvider).valueOrNull;
    final activeMode = pairingState?.appMode ?? AppMode.elder;
    final isCaregiverVerified = pairingState?.isCaregiverVerified ?? false;
    final engineState = ref.watch(alarmEngineProvider).valueOrNull;
    final activeCycle = engineState?.cycle;
    final activeStage = activeCycle?.currentStage;
    final isMonitoringRemote =
        ref.watch(caregiverDashboardProvider).valueOrNull?.isMonitoringRemoteElder ??
            false;

    // Senior safety rule: an active alarm wake screen in Elder Mode is NEVER blocked.
    if (activeMode == AppMode.elder &&
        activeStage != null &&
        activeStage.requiresFullScreenWake) {
      return const ElderHomeScreen();
    }

    // Same-device testing: when a local scheduled alarm rings while on Caregiver Dashboard,
    // pop up the full-screen Fake Call wake screen immediately (with a return-to-dashboard pill).
    if (activeMode == AppMode.caregiver &&
        !isMonitoringRemote &&
        activeCycle != null &&
        activeStage != null &&
        activeStage.requiresFullScreenWake &&
        _dismissedCaregiverWakeCycleId != activeCycle.cycleId) {
      return FullScreenAlarmWakeScreen(
        cycle: activeCycle,
        reminderStyle: engineState!.schedule.reminderStyle,
        onConfirmSafe: () async {
          _dismissedCaregiverWakeCycleId = null;
          await ref.read(alarmEngineProvider.notifier).confirmSafeFromAlarm();
        },
        onReturnToDashboard: () {
          setState(() => _dismissedCaregiverWakeCycleId = activeCycle.cycleId);
        },
      );
    }

    final gateState =
        ref.watch(appGateProvider).valueOrNull ?? const AppGateState.initial();

    if (gateState.isAccountBlocked) {
      return BlockedScreen(
        reason: gateState.blockedReason,
        onLogout: () {
          unawaited(
            ref.read(accountControllerProvider.notifier).logoutCurrentSession(),
          );
        },
      );
    }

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
