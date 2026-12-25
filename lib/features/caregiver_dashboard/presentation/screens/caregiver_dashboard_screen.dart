import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tameni/core/constants/alarm_constants.dart';
import 'package:tameni/core/constants/storage_keys.dart';
import 'package:tameni/core/theme/app_dimensions.dart';
import 'package:tameni/core/theme/app_theme.dart';
import 'package:tameni/core/utils/core_providers.dart';
import 'package:tameni/core/widgets/tameni_ui_components.dart';
import 'package:tameni/features/account/presentation/screens/account_profile_screen.dart';
import 'package:tameni/features/alarm_engine/data/services/native_alarm_feedback_service.dart';
import 'package:tameni/features/alarm_engine/domain/entities/alarm_schedule_config.dart';
import 'package:tameni/features/alarm_engine/domain/entities/alarm_time_slot.dart';
import 'package:tameni/features/alarm_engine/domain/entities/device_heartbeat.dart';
import 'package:tameni/features/alarm_engine/domain/entities/escalation_policy.dart';
import 'package:tameni/features/alarm_engine/domain/entities/escalation_stage.dart';
import 'package:tameni/features/alarm_engine/domain/entities/reminder_style.dart';
import 'package:tameni/features/alarm_engine/domain/exceptions/schedule_overlap_exception.dart';
import 'package:tameni/features/alarm_engine/presentation/providers/alarm_engine_providers.dart';
import 'package:tameni/features/alarm_engine/presentation/screens/alarm_permissions_onboarding_screen.dart';
import 'package:tameni/features/app_gate/presentation/providers/app_gate_providers.dart';
import 'package:tameni/features/caregiver_dashboard/domain/services/privacy_location_guard.dart';
import 'package:tameni/features/caregiver_dashboard/presentation/providers/caregiver_providers.dart';
import 'package:tameni/features/donations/presentation/screens/donations_screen.dart';
import 'package:tameni/features/extras/presentation/screens/notifications_log_screen.dart';
import 'package:tameni/features/extras/presentation/screens/onboarding_guide_screen.dart';
import 'package:tameni/features/extras/presentation/screens/privacy_policy_screen.dart';
import 'package:tameni/features/pairing/presentation/screens/pairing_screen.dart';
import 'package:tameni/features/sos/data/services/native_safety_bridge.dart';
import 'package:tameni/features/sos/presentation/screens/nearby_sos_screen.dart';
import 'package:tameni/features/support/presentation/screens/support_tickets_screen.dart';
import 'package:tameni/l10n/app_localizations.dart';

/// Structured Caregiver Mode dashboard with RBAC, live 2-phone sync, heartbeat, privacy, and audit trails.
class CaregiverDashboardScreen extends ConsumerStatefulWidget {
  const CaregiverDashboardScreen({super.key});

  @override
  ConsumerState<CaregiverDashboardScreen> createState() =>
      _CaregiverDashboardScreenState();
}

class _CaregiverDashboardScreenState
    extends ConsumerState<CaregiverDashboardScreen> {
  Timer? _livePollTimer;

  @override
  void initState() {
    super.initState();
    if (ref.read(tameniApiClientProvider).isConfigured) {
      _livePollTimer = Timer.periodic(const Duration(seconds: 20), (_) {
        if (!mounted) return;
        unawaited(
          ref
              .read(caregiverDashboardProvider.notifier)
              .refreshRemoteDashboard(),
        );
      });
    }
  }

  @override
  void dispose() {
    _livePollTimer?.cancel();
    _livePollTimer = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final semantics = theme.extension<TameniSemanticColors>()!;
    final dashAsync = ref.watch(caregiverDashboardProvider);
    final engineAsync = ref.watch(alarmEngineProvider);
    final gateState =
        ref.watch(appGateProvider).valueOrNull ?? const AppGateState.initial();

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: <Widget>[
            Container(
              padding: const EdgeInsetsDirectional.all(AppDimensions.spaceXs),
              decoration: BoxDecoration(
                color: semantics.safeContainer,
                borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
              ),
              child: Icon(
                Icons.shield_rounded,
                color: semantics.safe,
                size: AppDimensions.caregiverIconSize,
              ),
            ),
            const SizedBox(width: AppDimensions.spaceSm),
            Expanded(
              child: Text(
                l10n.caregiverDashboardTitle,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        actions: <Widget>[
          IconButton(
            tooltip: l10n.caregiverRefreshRemoteTooltip,
            onPressed: () {
              HapticFeedback.selectionClick().ignore();
              unawaited(
                ref
                    .read(caregiverDashboardProvider.notifier)
                    .refreshRemoteDashboard(),
              );
            },
            icon: const Icon(Icons.refresh_rounded),
          ),
          Padding(
            padding: const EdgeInsetsDirectional.only(end: AppDimensions.spaceSm),
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                backgroundColor: semantics.safeContainer,
                foregroundColor: semantics.safe,
                side: BorderSide(color: semantics.safeBorder),
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: AppDimensions.spaceMd,
                  vertical: AppDimensions.spaceSm,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppDimensions.radiusXl),
                ),
              ),
              onPressed: () {
                HapticFeedback.selectionClick();
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const PairingScreen(),
                  ),
                );
              },
              icon: const Icon(Icons.qr_code_rounded),
              label: Text(l10n.caregiverOpenPairingAction),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: dashAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => Center(
            child: Padding(
              padding: AppDimensions.caregiverScreenPadding,
              child: Text(error.toString(), style: theme.textTheme.bodyMedium),
            ),
          ),
          data: (dash) {
            if (!dash.isAuthorized) {
              return _LockedRbacView(
                l10n: l10n,
                theme: theme,
                semantics: semantics,
              );
            }

            return engineAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => Center(
                child: Padding(
                  padding: AppDimensions.caregiverScreenPadding,
                  child: Text(error.toString(), style: theme.textTheme.bodyMedium),
                ),
              ),
              data: (engine) {
                final remote = dash.remoteSnapshot;
                final effectiveStage =
                    remote?.currentStage ?? engine.cycle.currentStage;
                final effectiveHeartbeat =
                    remote?.heartbeat ?? engine.heartbeat;
                final effectiveSchedule = remote?.schedule ?? engine.schedule;
                final locationActive = PrivacyLocationGuard.canTransmitLocation(
                  currentStage: effectiveStage,
                  hasExplicitConsent: dash.locationConsent,
                );

                return RefreshIndicator(
                  onRefresh: () => ref
                      .read(caregiverDashboardProvider.notifier)
                      .refreshRemoteDashboard(),
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: AppDimensions.caregiverScreenPadding,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        if (remote != null && remote.hasActiveSos) ...<Widget>[
                          Container(
                            decoration: BoxDecoration(
                              color: semantics.emergencyContainer,
                              borderRadius: BorderRadius.circular(
                                AppDimensions.radiusLg,
                              ),
                              border: Border.all(
                                color: semantics.emergency,
                                width: AppDimensions.borderEmphasis,
                              ),
                              boxShadow: <BoxShadow>[
                                BoxShadow(
                                  color: semantics.emergencyShadow,
                                  blurRadius: 16,
                                  offset: const Offset(0, 6),
                                ),
                              ],
                            ),
                            padding: AppDimensions.caregiverCardPadding,
                            child: Row(
                              children: <Widget>[
                                TameniIconMedallion(
                                  icon: Icons.sos_rounded,
                                  iconColor: semantics.onEmergency,
                                  backgroundColor: semantics.emergency,
                                  haloColor: semantics.emergencyHalo,
                                  iconSize: AppDimensions.caregiverIconSize,
                                  innerPadding: AppDimensions.spaceSm,
                                  haloPadding: AppDimensions.spaceXs,
                                ),
                                const SizedBox(width: AppDimensions.spaceMd),
                                Expanded(
                                  child: Text(
                                    l10n.caregiverActiveRemoteSosBanner(
                                      remote.deviceName,
                                    ),
                                    style: theme.textTheme.titleMedium?.copyWith(
                                      color: semantics.emergencyTextDark,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: AppDimensions.spaceMd),
                        ],
                        _LiveHeartbeatHeroCard(
                          stage: effectiveStage,
                          heartbeat: effectiveHeartbeat,
                          pendingSyncCount: dash.isMonitoringRemoteElder
                              ? 0
                              : engine.pendingSyncCount,
                          elderDeviceName: remote?.deviceName,
                          elderNationalIdMasked: remote?.nationalIdMasked,
                          lastRemoteSyncedAt: remote?.lastSyncedAt,
                          isPushConnected: dash.isPushConnected,
                          l10n: l10n,
                          theme: theme,
                          semantics: semantics,
                          onSyncNow: () async {
                            await ref
                                .read(caregiverDashboardProvider.notifier)
                                .refreshRemoteDashboard();
                            final summary = await ref
                                .read(alarmEngineProvider.notifier)
                                .flushOfflineQueue();
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  summary.isConfigured
                                      ? l10n.caregiverSyncSuccessMsg
                                      : l10n.caregiverSyncNotConfiguredMsg,
                                ),
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: AppDimensions.spaceMd),
                        _ScheduleCard(
                          schedule: effectiveSchedule,
                          l10n: l10n,
                          theme: theme,
                          semantics: semantics,
                          onEditTime: () => _pickAlarmTime(
                            context,
                            ref,
                            effectiveSchedule,
                            l10n,
                          ),
                          onEditSlot: (slot) => _editSpecificSlot(
                            context,
                            ref,
                            effectiveSchedule,
                            slot,
                            l10n,
                          ),
                          onAddSlot: () => _addAlarmSlot(
                            context,
                            ref,
                            effectiveSchedule,
                            l10n,
                          ),
                          onRemoveSlot: (slot) async {
                            final updated =
                                effectiveSchedule.withRemovedSlot(slot);
                            await ref
                                .read(caregiverDashboardProvider.notifier)
                                .updateSchedule(updated);
                          },
                          onSelectPreset: () => _showIntervalPresetDialog(
                            context,
                            ref,
                            effectiveSchedule,
                            l10n,
                          ),
                          onChangePolicy: (policy) async {
                            await ref
                                .read(caregiverDashboardProvider.notifier)
                                .updateSchedule(
                                  effectiveSchedule.copyWith(policy: policy),
                                );
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(l10n.caregiverScheduleUpdatedMsg),
                              ),
                            );
                          },
                          onQuickTestIn1Min: () => _scheduleQuickTestIn1Min(
                            context,
                            ref,
                            effectiveSchedule,
                            l10n,
                          ),
                          onChangeReminderStyle: (style) async {
                            await ref
                                .read(caregiverDashboardProvider.notifier)
                                .updateSchedule(
                                  effectiveSchedule.copyWith(
                                    reminderStyle: style,
                                  ),
                                );
                          },
                          onChangeStage2Hours: (hours) async {
                            await ref
                                .read(caregiverDashboardProvider.notifier)
                                .updateSchedule(
                                  effectiveSchedule.copyWith(
                                    stage2AfterMinutes: hours * 60,
                                  ),
                                );
                          },
                        ),
                        const SizedBox(height: AppDimensions.spaceMd),
                        _EmergencyContactsCard(
                          dash: dash,
                          l10n: l10n,
                          theme: theme,
                          semantics: semantics,
                          onAddContact: () =>
                              _showAddContactDialog(context, ref, l10n),
                          onDeleteContact: (id) {
                            ref
                                .read(caregiverDashboardProvider.notifier)
                                .removeEmergencyContact(id);
                          },
                        ),
                        const SizedBox(height: AppDimensions.spaceMd),
                        _PrivacyLocationCard(
                          l10n: l10n,
                          theme: theme,
                          semantics: semantics,
                          consentEnabled: dash.locationConsent,
                          isTransmittingNow: locationActive,
                          onConsentChanged: (value) {
                            ref
                                .read(caregiverDashboardProvider.notifier)
                                .setLocationConsent(value);
                          },
                        ),
                        const SizedBox(height: AppDimensions.spaceMd),
                        _BiometricSecurityCard(
                          l10n: l10n,
                          theme: theme,
                          semantics: semantics,
                          enabled: gateState.biometricLockEnabled,
                          hardwareAvailable:
                              gateState.biometricHardwareAvailable,
                          onChanged: (value) async {
                            await ref
                                .read(caregiverDashboardProvider.notifier)
                                .setBiometricLock(value);
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  value
                                      ? l10n.caregiverBiometricEnabledMsg
                                      : l10n.caregiverBiometricDisabledMsg,
                                ),
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: AppDimensions.spaceMd),
                        _SimulationToolsCard(
                          engine: engine,
                          l10n: l10n,
                          theme: theme,
                          semantics: semantics,
                          onTestAlarmAudio: () async {
                            HapticFeedback.mediumImpact().ignore();
                            final feedback =
                                ref.read(alarmFeedbackServiceProvider);
                            if (feedback is NativeAlarmFeedbackService) {
                              await feedback.playAlarmTestPreview();
                            } else {
                              await feedback.playGentleAlarm();
                            }
                          },
                          onTriggerStage1: () async {
                            await ref
                                .read(alarmEngineProvider.notifier)
                                .triggerStage1Now();
                          },
                          onAdvanceStage: () async {
                            final sent = await ref
                                .read(alarmEngineProvider.notifier)
                                .advanceEscalationStageNow();
                            if (!context.mounted) return;
                            final updatedStage = ref
                                .read(alarmEngineProvider)
                                .valueOrNull
                                ?.cycle
                                .currentStage;
                            if (updatedStage ==
                                EscalationStage.escalatedEmergency) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    sent
                                        ? l10n.caregiverEmergencyAlertSentMsg
                                        : l10n
                                            .caregiverEmergencyAlertCooldownMsg,
                                  ),
                                ),
                              );
                              ref.invalidate(caregiverDashboardProvider);
                            }
                          },
                        ),
                        const SizedBox(height: AppDimensions.spaceMd),
                        _LogsCard(
                          dash: dash,
                          l10n: l10n,
                          theme: theme,
                          semantics: semantics,
                        ),
                        const SizedBox(height: AppDimensions.spaceMd),
                        _ServicesHubCard(
                          l10n: l10n,
                          theme: theme,
                          semantics: semantics,
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }

  Future<void> _pickAlarmTime(
    BuildContext context,
    WidgetRef ref,
    AlarmScheduleConfig schedule,
    AppLocalizations l10n,
  ) async {
    await _editSpecificSlot(context, ref, schedule, schedule.slots.first, l10n);
  }

  Future<void> _editSpecificSlot(
    BuildContext context,
    WidgetRef ref,
    AlarmScheduleConfig schedule,
    AlarmTimeSlot targetSlot,
    AppLocalizations l10n,
  ) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: targetSlot.hour,
        minute: targetSlot.minute,
      ),
    );
    if (picked == null) return;

    try {
      final updated = schedule.withReplacedSlot(
        targetSlot,
        AlarmTimeSlot(hour: picked.hour, minute: picked.minute),
      );
      await ref.read(caregiverDashboardProvider.notifier).updateSchedule(updated);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.caregiverScheduleUpdatedMsg)),
      );
    } on ScheduleOverlapException catch (ex) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.caregiverSlotOverlapError(ex.minimumGapMinutes)),
        ),
      );
    }
  }

  Future<void> _scheduleQuickTestIn1Min(
    BuildContext context,
    WidgetRef ref,
    AlarmScheduleConfig schedule,
    AppLocalizations l10n,
  ) async {
    final nowLocal = ref.read(clockProvider)().toLocal();
    final targetLocal = nowLocal.add(const Duration(minutes: 1));
    final testSlot = AlarmTimeSlot(
      hour: targetLocal.hour,
      minute: targetLocal.minute,
    );

    // Keep existing non-overlapping slots and add the 1-minute test slot cleanly.
    final fastPolicy = const EscalationPolicy(
      stage1Duration: Duration(minutes: 2),
      stage2Duration: Duration(minutes: 2),
      stage3Duration: Duration(minutes: 2),
    );
    final candidateConfig = schedule.copyWith(
      policy: fastPolicy,
      reminderStyle: ReminderStyle.fullScreenCall,
      isEnabled: true,
    );
    final compatibleExisting = candidateConfig.slots
        .where(
          (s) =>
              s.circularDistanceMinutes(testSlot) >=
              candidateConfig.minimumSlotGapMinutes,
        )
        .toList();
    final updated = candidateConfig.copyWith(
      slots: <AlarmTimeSlot>[...compatibleExisting, testSlot],
    );

    await ref.read(caregiverDashboardProvider.notifier).updateSchedule(updated);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          l10n.caregiverQuickTestScheduledMsg(testSlot.formattedTime),
        ),
      ),
    );
  }

  Future<void> _addAlarmSlot(
    BuildContext context,
    WidgetRef ref,
    AlarmScheduleConfig schedule,
    AppLocalizations l10n,
  ) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: (schedule.slots.last.hour + 4) % 24,
        minute: 0,
      ),
    );
    if (picked == null) return;

    try {
      final updated = schedule.withAddedSlot(
        AlarmTimeSlot(hour: picked.hour, minute: picked.minute),
      );
      await ref.read(caregiverDashboardProvider.notifier).updateSchedule(updated);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.caregiverScheduleUpdatedMsg)),
      );
    } on ScheduleOverlapException catch (ex) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.caregiverSlotOverlapError(ex.minimumGapMinutes)),
        ),
      );
    }
  }

  Future<void> _showIntervalPresetDialog(
    BuildContext context,
    WidgetRef ref,
    AlarmScheduleConfig schedule,
    AppLocalizations l10n,
  ) async {
    final intervalHours = await showDialog<int>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        title: Text(l10n.caregiverPresetDialogTitle),
        children: <Widget>[
          SimpleDialogOption(
            onPressed: () => Navigator.of(dialogContext).pop(12),
            child: Text(l10n.caregiverPreset2x),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.of(dialogContext).pop(6),
            child: Text(l10n.caregiverPreset3x),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.of(dialogContext).pop(4),
            child: Text(l10n.caregiverPreset4x),
          ),
        ],
      ),
    );
    if (intervalHours == null) return;

    try {
      final generatedSlots = AlarmTimeSlot.generateAwakeIntervalSlots(
        intervalHours: intervalHours,
      );
      final updated = schedule.withValidatedSlots(generatedSlots);
      await ref.read(caregiverDashboardProvider.notifier).updateSchedule(updated);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.caregiverScheduleUpdatedMsg)),
      );
    } on ScheduleOverlapException catch (ex) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.caregiverSlotOverlapError(ex.minimumGapMinutes)),
        ),
      );
    }
  }

  Future<void> _showAddContactDialog(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
  ) async {
    final nameCtrl = TextEditingController();
    final relationCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final telegramCtrl = TextEditingController();
    final personalMsgCtrl = TextEditingController();
    String? errorText;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(l10n.caregiverAddContactButton),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    TextField(
                      controller: nameCtrl,
                      decoration: InputDecoration(
                        labelText: l10n.caregiverContactNameLabel,
                      ),
                    ),
                    const SizedBox(height: AppDimensions.spaceSm),
                    TextField(
                      controller: relationCtrl,
                      decoration: InputDecoration(
                        labelText: l10n.caregiverContactRelationLabel,
                      ),
                    ),
                    const SizedBox(height: AppDimensions.spaceSm),
                    TextField(
                      controller: phoneCtrl,
                      keyboardType: TextInputType.phone,
                      decoration: InputDecoration(
                        labelText: l10n.caregiverContactPhoneLabel,
                      ),
                    ),
                    const SizedBox(height: AppDimensions.spaceSm),
                    TextField(
                      controller: telegramCtrl,
                      decoration: InputDecoration(
                        labelText: l10n.caregiverContactTelegramLabel,
                      ),
                    ),
                    const SizedBox(height: AppDimensions.spaceSm),
                    TextField(
                      controller: personalMsgCtrl,
                      maxLines: 3,
                      maxLength: 500,
                      decoration: InputDecoration(
                        labelText: l10n.caregiverContactPersonalMsgLabel,
                      ),
                    ),
                    if (errorText != null) ...<Widget>[
                      const SizedBox(height: AppDimensions.spaceSm),
                      Text(
                        errorText!,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Theme.of(context).colorScheme.error,
                            ),
                      ),
                    ],
                  ],
                ),
              ),
              actions: <Widget>[
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: Text(l10n.caregiverCancelButton),
                ),
                ElevatedButton(
                  onPressed: () async {
                    try {
                      await ref
                          .read(caregiverDashboardProvider.notifier)
                          .addEmergencyContact(
                            name: nameCtrl.text,
                            relationship: relationCtrl.text,
                            rawPhone: phoneCtrl.text,
                            telegramUsername: telegramCtrl.text,
                            personalMessage: personalMsgCtrl.text,
                          );
                      if (dialogContext.mounted) {
                        Navigator.of(dialogContext).pop();
                      }
                    } on FormatException catch (ex) {
                      setDialogState(
                        () => errorText =
                            ex.message == 'INVALID_TELEGRAM_USERNAME'
                                ? l10n.caregiverInvalidTelegramError
                                : l10n.caregiverInvalidPhoneError,
                      );
                    }
                  },
                  child: Text(l10n.caregiverSaveButton),
                ),
              ],
            );
          },
        );
      },
    );

    nameCtrl.dispose();
    relationCtrl.dispose();
    phoneCtrl.dispose();
    telegramCtrl.dispose();
    personalMsgCtrl.dispose();
  }
}

class _LockedRbacView extends StatelessWidget {
  const _LockedRbacView({
    required this.l10n,
    required this.theme,
    required this.semantics,
  });

  final AppLocalizations l10n;
  final ThemeData theme;
  final TameniSemanticColors semantics;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: AppDimensions.caregiverScreenPadding,
        child: Card(
          child: Padding(
            padding: AppDimensions.cardContentPadding,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Center(
                  child: TameniIconMedallion(
                    icon: Icons.lock_outline_rounded,
                    iconColor: semantics.warning,
                    backgroundColor: semantics.warningContainer,
                    haloColor: semantics.warningHalo,
                    iconSize: AppDimensions.elderStatusIconSize,
                  ),
                ),
                const SizedBox(height: AppDimensions.spaceMd),
                Text(
                  l10n.caregiverLockedTitle,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleLarge,
                ),
                const SizedBox(height: AppDimensions.spaceSm),
                Text(
                  l10n.caregiverLockedBody,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: AppDimensions.spaceLg),
                ElevatedButton.icon(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const PairingScreen(),
                      ),
                    );
                  },
                  icon: const Icon(Icons.qr_code_2_rounded),
                  label: Text(l10n.caregiverLockedAction),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LiveHeartbeatHeroCard extends StatelessWidget {
  const _LiveHeartbeatHeroCard({
    required this.stage,
    required this.heartbeat,
    required this.pendingSyncCount,
    this.elderDeviceName,
    this.elderNationalIdMasked,
    this.lastRemoteSyncedAt,
    required this.isPushConnected,
    required this.l10n,
    required this.theme,
    required this.semantics,
    required this.onSyncNow,
  });

  final EscalationStage stage;
  final DeviceHeartbeat heartbeat;
  final int pendingSyncCount;
  final String? elderDeviceName;
  final String? elderNationalIdMasked;
  final DateTime? lastRemoteSyncedAt;
  final bool isPushConnected;
  final AppLocalizations l10n;
  final ThemeData theme;
  final TameniSemanticColors semantics;
  final VoidCallback onSyncNow;

  @override
  Widget build(BuildContext context) {
    final stageLabel = _stageLabel(stage, l10n);
    final isUrgentStage = stage == EscalationStage.escalatedEmergency ||
        stage == EscalationStage.stage3Urgent;
    final isWarnStage = stage == EscalationStage.stage2Reminder;
    final stageColor = isUrgentStage
        ? semantics.emergency
        : (isWarnStage ? semantics.warning : semantics.safe);
    final stageBg = isUrgentStage
        ? semantics.emergencyContainer
        : (isWarnStage ? semantics.warningContainer : semantics.safeContainer);
    final stageBorder = isUrgentStage
        ? semantics.emergencyBorder
        : (isWarnStage ? semantics.warningBorder : semantics.safeBorder);

    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
        border: Border.all(
          color: isUrgentStage ? semantics.emergency : semantics.cardBorder,
          width: isUrgentStage
              ? AppDimensions.borderEmphasis
              : AppDimensions.borderSubtle,
        ),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: semantics.subtleShadow,
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          // Rich Branded Top Header Strip
          Container(
            padding: AppDimensions.caregiverCardPadding,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: AlignmentDirectional.topStart,
                end: AlignmentDirectional.bottomEnd,
                colors: isUrgentStage
                    ? <Color>[semantics.emergency, semantics.emergencyTextDark]
                    : <Color>[semantics.safe, semantics.safeDark],
              ),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(AppDimensions.radiusLg - 1),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Container(
                      padding:
                          const EdgeInsetsDirectional.all(AppDimensions.spaceSm),
                      decoration: BoxDecoration(
                        color: semantics.onSafe.withValues(alpha: 0.18),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        stage == EscalationStage.acknowledged
                            ? Icons.check_circle_rounded
                            : Icons.monitor_heart_rounded,
                        color: semantics.onSafe,
                        size: AppDimensions.caregiverIconSize + 4,
                      ),
                    ),
                    const SizedBox(width: AppDimensions.spaceMd),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            l10n.caregiverLiveStatusTitle,
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: semantics.onSafe,
                            ),
                          ),
                          if (elderDeviceName != null &&
                              elderDeviceName!.isNotEmpty)
                            Text(
                              elderNationalIdMasked != null &&
                                      elderNationalIdMasked!.isNotEmpty
                                  ? '${l10n.pairingMonitoringElderLabel(elderDeviceName!)} • $elderNationalIdMasked'
                                  : l10n.pairingMonitoringElderLabel(
                                      elderDeviceName!,
                                    ),
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: semantics.onSafe.withValues(alpha: 0.9),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppDimensions.spaceMd),
                TameniStatusPill(
                  icon: stage == EscalationStage.acknowledged
                      ? Icons.verified_rounded
                      : Icons.notifications_active_rounded,
                  label: stageLabel,
                  foregroundColor: stageColor,
                  backgroundColor: stageBg,
                  borderColor: stageBorder,
                  textStyle: theme.textTheme.titleSmall,
                ),
              ],
            ),
          ),

          // Metric Pills Body
          Padding(
            padding: AppDimensions.caregiverCardPadding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Wrap(
                  spacing: AppDimensions.spaceSm,
                  runSpacing: AppDimensions.spaceSm,
                  children: <Widget>[
                    TameniMetricTile(
                      icon: heartbeat.isLowBattery
                          ? Icons.battery_alert_rounded
                          : Icons.battery_charging_full_rounded,
                      label:
                          l10n.caregiverBatteryLabel(heartbeat.batteryPercent),
                      accentColor: heartbeat.isLowBattery
                          ? semantics.emergency
                          : semantics.safe,
                      backgroundColor: heartbeat.isLowBattery
                          ? semantics.emergencyContainer
                          : semantics.warmInset,
                      borderColor: heartbeat.isLowBattery
                          ? semantics.emergencyBorder
                          : semantics.cardBorder,
                    ),
                    TameniMetricTile(
                      icon: heartbeat.isOnline
                          ? Icons.wifi_rounded
                          : Icons.wifi_off_rounded,
                      label: heartbeat.isOnline
                          ? l10n.caregiverDeviceOnline
                          : l10n.caregiverDeviceOffline,
                      accentColor: heartbeat.isOnline
                          ? semantics.safe
                          : semantics.warning,
                      backgroundColor: semantics.warmInset,
                    ),
                    TameniMetricTile(
                      icon: isPushConnected
                          ? Icons.notifications_active_rounded
                          : Icons.notifications_paused_rounded,
                      label: isPushConnected
                          ? l10n.caregiverFcmReadyBadge
                          : l10n.caregiverFcmPendingSetupBadge,
                      accentColor:
                          isPushConnected ? semantics.safe : semantics.warning,
                      backgroundColor: semantics.warmInset,
                    ),
                    if (pendingSyncCount > 0)
                      TameniMetricTile(
                        icon: Icons.sync_rounded,
                        label:
                            '${l10n.caregiverPendingSyncBadge(pendingSyncCount)} • ${l10n.caregiverSyncNowButton}',
                        accentColor: semantics.warning,
                        backgroundColor: semantics.warningContainer,
                        borderColor: semantics.warningBorder,
                        onTap: onSyncNow,
                      ),
                    if (lastRemoteSyncedAt != null)
                      TameniMetricTile(
                        icon: Icons.cloud_done_rounded,
                        label: l10n.caregiverLastLiveSyncBadge(
                          _formatLocalTime(lastRemoteSyncedAt!),
                        ),
                        accentColor: semantics.safe,
                        backgroundColor: semantics.safeContainer,
                        borderColor: semantics.safeBorder,
                        onTap: onSyncNow,
                      ),
                  ],
                ),
                if (heartbeat.isLowBattery) ...<Widget>[
                  const SizedBox(height: AppDimensions.spaceMd),
                  Container(
                    padding: const EdgeInsetsDirectional.all(
                      AppDimensions.spaceMd,
                    ),
                    decoration: BoxDecoration(
                      color: semantics.emergencyContainer,
                      borderRadius: BorderRadius.circular(
                        AppDimensions.statusBadgeRadius,
                      ),
                      border: Border.all(color: semantics.emergencyBorder),
                    ),
                    child: Row(
                      children: <Widget>[
                        Icon(
                          Icons.warning_amber_rounded,
                          color: semantics.emergency,
                        ),
                        const SizedBox(width: AppDimensions.spaceSm),
                        Expanded(
                          child: Text(
                            l10n.caregiverLowBatteryWarning,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: semantics.emergencyTextDark,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _formatLocalTime(DateTime utcTime) {
    final local = utcTime.toLocal();
    final hh = local.hour.toString().padLeft(2, '0');
    final mm = local.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }

  String _stageLabel(EscalationStage stage, AppLocalizations l10n) {
    switch (stage) {
      case EscalationStage.idle:
        return l10n.statusIdle;
      case EscalationStage.stage1Gentle:
        return l10n.statusStage1Gentle;
      case EscalationStage.stage2Reminder:
        return l10n.statusStage2Reminder;
      case EscalationStage.stage3Urgent:
        return l10n.statusStage3Urgent;
      case EscalationStage.escalatedEmergency:
        return l10n.statusEscalatedEmergency;
      case EscalationStage.acknowledged:
        return l10n.statusAcknowledged;
    }
  }
}

class _PrivacyLocationCard extends StatelessWidget {
  const _PrivacyLocationCard({
    required this.l10n,
    required this.theme,
    required this.semantics,
    required this.consentEnabled,
    required this.isTransmittingNow,
    required this.onConsentChanged,
  });

  final AppLocalizations l10n;
  final ThemeData theme;
  final TameniSemanticColors semantics;
  final bool consentEnabled;
  final bool isTransmittingNow;
  final ValueChanged<bool> onConsentChanged;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: AppDimensions.caregiverCardPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            TameniSectionHeader(
              icon: Icons.location_on_outlined,
              title: l10n.caregiverPrivacyLocationTitle,
              subtitle: l10n.caregiverPrivacyLocationRule,
            ),
            const SizedBox(height: AppDimensions.spaceSm),
            SwitchListTile(
              contentPadding: EdgeInsetsDirectional.zero,
              title: Text(l10n.caregiverPrivacyLocationConsentLabel),
              value: consentEnabled,
              onChanged: onConsentChanged,
            ),
            TameniStatusPill(
              icon: isTransmittingNow
                  ? Icons.location_on_rounded
                  : Icons.location_off_rounded,
              label: isTransmittingNow
                  ? l10n.caregiverPrivacyLocationActive
                  : l10n.caregiverPrivacyLocationInactive,
              foregroundColor:
                  isTransmittingNow ? semantics.emergency : semantics.safe,
              backgroundColor: isTransmittingNow
                  ? semantics.emergencyContainer
                  : semantics.safeContainer,
              borderColor: isTransmittingNow
                  ? semantics.emergencyBorder
                  : semantics.safeBorder,
            ),
          ],
        ),
      ),
    );
  }
}

class _BiometricSecurityCard extends StatelessWidget {
  const _BiometricSecurityCard({
    required this.l10n,
    required this.theme,
    required this.semantics,
    required this.enabled,
    required this.hardwareAvailable,
    required this.onChanged,
  });

  final AppLocalizations l10n;
  final ThemeData theme;
  final TameniSemanticColors semantics;
  final bool enabled;
  final bool hardwareAvailable;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: AppDimensions.caregiverCardPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            TameniSectionHeader(
              icon: Icons.fingerprint_rounded,
              title: l10n.caregiverBiometricTitle,
              subtitle: l10n.caregiverBiometricRule,
              accentColor: enabled ? semantics.safe : semantics.warning,
              badgeBackground:
                  enabled ? semantics.safeContainer : semantics.warningContainer,
            ),
            const SizedBox(height: AppDimensions.spaceSm),
            SwitchListTile(
              key: const Key('caregiver_biometric_lock_switch'),
              contentPadding: EdgeInsetsDirectional.zero,
              title: Text(l10n.caregiverBiometricSwitchLabel),
              value: enabled,
              onChanged: hardwareAvailable || enabled ? onChanged : null,
            ),
            if (!hardwareAvailable)
              Text(
                l10n.caregiverBiometricUnavailableNote,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: semantics.warningTextDark,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ScheduleCard extends StatelessWidget {
  const _ScheduleCard({
    required this.schedule,
    required this.l10n,
    required this.theme,
    required this.semantics,
    required this.onEditTime,
    required this.onEditSlot,
    required this.onAddSlot,
    required this.onRemoveSlot,
    required this.onSelectPreset,
    required this.onChangePolicy,
    required this.onQuickTestIn1Min,
    required this.onChangeReminderStyle,
    required this.onChangeStage2Hours,
  });

  final AlarmScheduleConfig schedule;
  final AppLocalizations l10n;
  final ThemeData theme;
  final TameniSemanticColors semantics;
  final VoidCallback onEditTime;
  final ValueChanged<AlarmTimeSlot> onEditSlot;
  final VoidCallback onAddSlot;
  final ValueChanged<AlarmTimeSlot> onRemoveSlot;
  final VoidCallback onSelectPreset;
  final ValueChanged<EscalationPolicy> onChangePolicy;
  final VoidCallback onQuickTestIn1Min;
  final ValueChanged<ReminderStyle> onChangeReminderStyle;
  final ValueChanged<int> onChangeStage2Hours;

  @override
  Widget build(BuildContext context) {
    final policy = schedule.policy;
    final slots = schedule.slots;
    final stage2Hours = (schedule.stage2AfterMinutes / 60).round();
    final isFast = policy.stage1Duration.inMinutes == 2;
    final isMedium = policy.stage1Duration.inMinutes == 10;
    final isStandard = policy.stage1Duration.inMinutes == 30;
    return Card(
      child: Padding(
        padding: AppDimensions.caregiverCardPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            TameniSectionHeader(
              icon: Icons.alarm_rounded,
              title: l10n.caregiverScheduleTitle,
              subtitle: l10n.caregiverDailyCheckInTime(
                schedule.formattedAllSlots,
              ),
              trailing: Chip(
                label: Text(
                  l10n.caregiverSlotsCountBadge(
                    slots.length,
                    AlarmConstants.maxDailyAlarmSlots,
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppDimensions.spaceSm),
            Text(
              l10n.caregiverTapSlotToEditHint,
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: AppDimensions.spaceSm),
            Wrap(
              spacing: AppDimensions.spaceSm,
              runSpacing: AppDimensions.spaceSm,
              children: slots
                  .map(
                    (slot) => InputChip(
                      avatar: Icon(
                        Icons.schedule_rounded,
                        color: semantics.safe,
                      ),
                      label: Text(
                        slot.formattedTime,
                        style: theme.textTheme.titleSmall,
                      ),
                      onPressed: () => onEditSlot(slot),
                      onDeleted:
                          slots.length > 1 ? () => onRemoveSlot(slot) : null,
                    ),
                  )
                  .toList(growable: false),
            ),
            const SizedBox(height: AppDimensions.spaceMd),
            Text(
              l10n.caregiverEscalationSpeedLabel,
              style: theme.textTheme.titleSmall,
            ),
            const SizedBox(height: AppDimensions.spaceXs),
            Wrap(
              spacing: AppDimensions.spaceSm,
              runSpacing: AppDimensions.spaceXs,
              children: <Widget>[
                ChoiceChip(
                  label: Text(l10n.caregiverSpeedFastTest),
                  selected: isFast,
                  onSelected: (_) => onChangePolicy(
                    const EscalationPolicy(
                      stage1Duration: Duration(minutes: 2),
                      stage2Duration: Duration(minutes: 2),
                      stage3Duration: Duration(minutes: 2),
                    ),
                  ),
                ),
                ChoiceChip(
                  label: Text(l10n.caregiverSpeedMedium),
                  selected: isMedium,
                  onSelected: (_) => onChangePolicy(
                    const EscalationPolicy(
                      stage1Duration: Duration(minutes: 10),
                      stage2Duration: Duration(minutes: 10),
                      stage3Duration: Duration(minutes: 10),
                    ),
                  ),
                ),
                ChoiceChip(
                  label: Text(l10n.caregiverSpeedStandard),
                  selected: isStandard,
                  onSelected: (_) => onChangePolicy(const EscalationPolicy()),
                ),
              ],
            ),
            const SizedBox(height: AppDimensions.spaceSm),
            Container(
              padding: const EdgeInsetsDirectional.all(AppDimensions.spaceSm),
              decoration: BoxDecoration(
                color: semantics.warmInset,
                borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
              ),
              child: Text(
                l10n.caregiverEscalationWindows(
                  policy.stage1Duration.inMinutes,
                  policy.stage2Duration.inMinutes,
                  policy.stage3Duration.inMinutes,
                ),
                style: theme.textTheme.bodySmall,
              ),
            ),
            const SizedBox(height: AppDimensions.spaceMd),
            Text(
              l10n.caregiverReminderStyleLabel,
              style: theme.textTheme.titleSmall,
            ),
            const SizedBox(height: AppDimensions.spaceXs),
            SegmentedButton<ReminderStyle>(
              segments: <ButtonSegment<ReminderStyle>>[
                ButtonSegment<ReminderStyle>(
                  value: ReminderStyle.fullScreenCall,
                  icon: const Icon(Icons.ring_volume_rounded),
                  label: Text(l10n.caregiverReminderStyleCall),
                ),
                ButtonSegment<ReminderStyle>(
                  value: ReminderStyle.notification,
                  icon: const Icon(Icons.notifications_rounded),
                  label: Text(l10n.caregiverReminderStyleNotification),
                ),
              ],
              selected: <ReminderStyle>{schedule.reminderStyle},
              onSelectionChanged: (selection) {
                if (selection.isNotEmpty) {
                  onChangeReminderStyle(selection.first);
                }
              },
            ),
            const SizedBox(height: AppDimensions.spaceMd),
            Text(
              l10n.caregiverStage2DelayLabel(stage2Hours),
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: AppDimensions.spaceXs),
            Wrap(
              spacing: AppDimensions.spaceSm,
              children: <int>[24, 48, 72]
                  .map(
                    (hours) => ChoiceChip(
                      label: Text(l10n.caregiverStage2HoursOption(hours)),
                      selected: stage2Hours == hours,
                      onSelected: (_) => onChangeStage2Hours(hours),
                    ),
                  )
                  .toList(growable: false),
            ),
            const SizedBox(height: AppDimensions.spaceMd),
            Wrap(
              spacing: AppDimensions.spaceSm,
              runSpacing: AppDimensions.spaceSm,
              children: <Widget>[
                OutlinedButton.icon(
                  onPressed: onEditTime,
                  icon: const Icon(Icons.access_time_rounded),
                  label: Text(l10n.caregiverEditTimeButton),
                ),
                OutlinedButton.icon(
                  onPressed: onAddSlot,
                  icon: const Icon(Icons.add_alarm_rounded),
                  label: Text(l10n.caregiverAddSlotButton),
                ),
                ElevatedButton.icon(
                  onPressed: onSelectPreset,
                  icon: const Icon(Icons.repeat_rounded),
                  label: Text(l10n.caregiverIntervalPresetButton),
                ),
                FilledButton.tonalIcon(
                  key: const Key('caregiver_quick_test_1min_button'),
                  onPressed: onQuickTestIn1Min,
                  icon: const Icon(Icons.timer_rounded),
                  label: Text(l10n.caregiverQuickTestIn1MinButton),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _EmergencyContactsCard extends StatelessWidget {
  const _EmergencyContactsCard({
    required this.dash,
    required this.l10n,
    required this.theme,
    required this.semantics,
    required this.onAddContact,
    required this.onDeleteContact,
  });

  final CaregiverDashboardState dash;
  final AppLocalizations l10n;
  final ThemeData theme;
  final TameniSemanticColors semantics;
  final VoidCallback onAddContact;
  final ValueChanged<String> onDeleteContact;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: AppDimensions.caregiverCardPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            TameniSectionHeader(
              icon: Icons.contact_phone_rounded,
              title: l10n.caregiverContactsTitle,
              subtitle: l10n.caregiverAutoDispatchNote,
              trailing: FilledButton.tonalIcon(
                onPressed: onAddContact,
                icon: const Icon(Icons.person_add_alt_1_rounded),
                label: Text(l10n.caregiverAddContactButton),
              ),
            ),
            if (dash.contacts.isEmpty)
              Padding(
                padding: const EdgeInsetsDirectional.only(
                  top: AppDimensions.spaceMd,
                ),
                child: Container(
                  padding: const EdgeInsetsDirectional.all(AppDimensions.spaceMd),
                  decoration: BoxDecoration(
                    color: semantics.warmInset,
                    borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
                  ),
                  child: Text(
                    l10n.caregiverNoContacts,
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
              )
            else ...<Widget>[
              const SizedBox(height: AppDimensions.spaceSm),
              ...dash.contacts.map((contact) {
                final initial = contact.name.trim().isNotEmpty
                    ? contact.name.trim().substring(0, 1)
                    : '؟';
                return Padding(
                  padding: const EdgeInsetsDirectional.only(
                    top: AppDimensions.spaceSm,
                  ),
                  child: Container(
                    decoration: BoxDecoration(
                      color: semantics.warmInset,
                      borderRadius:
                          BorderRadius.circular(AppDimensions.radiusSm),
                      border: Border.all(color: semantics.cardBorder),
                    ),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: semantics.safeContainer,
                        foregroundColor: semantics.safe,
                        child: Text(
                          initial,
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: semantics.safe,
                          ),
                        ),
                      ),
                      title: Text('${contact.name} (${contact.relationship})'),
                      subtitle: Text(
                        <String>[
                          contact.maskedPhone,
                          if (contact.telegramUsername != null)
                            contact.telegramUsername!,
                          if (contact.hasPersonalMessage)
                            l10n.caregiverPersonalMessageSavedBadge,
                        ].join(' • '),
                      ),
                      trailing: IconButton(
                        icon: Icon(
                          Icons.delete_outline_rounded,
                          color: semantics.emergency,
                        ),
                        onPressed: () => onDeleteContact(contact.id),
                      ),
                    ),
                  ),
                );
              }),
            ],
          ],
        ),
      ),
    );
  }
}

class _SimulationToolsCard extends StatelessWidget {
  const _SimulationToolsCard({
    required this.engine,
    required this.l10n,
    required this.theme,
    required this.semantics,
    required this.onTestAlarmAudio,
    required this.onTriggerStage1,
    required this.onAdvanceStage,
  });

  final AlarmEngineState engine;
  final AppLocalizations l10n;
  final ThemeData theme;
  final TameniSemanticColors semantics;
  final VoidCallback onTestAlarmAudio;
  final VoidCallback onTriggerStage1;
  final VoidCallback onAdvanceStage;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: AppDimensions.caregiverCardPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            TameniSectionHeader(
              icon: Icons.science_outlined,
              title: l10n.caregiverSimulationTitle,
              accentColor: semantics.warning,
              badgeBackground: semantics.warningContainer,
            ),
            const SizedBox(height: AppDimensions.spaceMd),
            Wrap(
              spacing: AppDimensions.spaceSm,
              runSpacing: AppDimensions.spaceSm,
              children: <Widget>[
                OutlinedButton.icon(
                  onPressed: onTestAlarmAudio,
                  icon: Icon(Icons.volume_up_rounded, color: semantics.safe),
                  label: Text(l10n.onboardingTestSoundButton),
                ),
                ElevatedButton.icon(
                  onPressed: onTriggerStage1,
                  icon: const Icon(Icons.alarm_rounded),
                  label: Text(l10n.caregiverTriggerStage1Button),
                ),
                OutlinedButton.icon(
                  onPressed: engine.cycle.currentStage.canBeAcknowledged &&
                          engine.cycle.currentStage !=
                              EscalationStage.escalatedEmergency
                      ? onAdvanceStage
                      : null,
                  icon:
                      Icon(Icons.fast_forward_rounded, color: semantics.warning),
                  label: Text(l10n.caregiverAdvanceStageButton),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _LogsCard extends StatelessWidget {
  const _LogsCard({
    required this.dash,
    required this.l10n,
    required this.theme,
    required this.semantics,
  });

  final CaregiverDashboardState dash;
  final AppLocalizations l10n;
  final ThemeData theme;
  final TameniSemanticColors semantics;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: AppDimensions.caregiverCardPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            TameniSectionHeader(
              icon: Icons.history_rounded,
              title: l10n.caregiverLogsTitle,
            ),
            const SizedBox(height: AppDimensions.spaceSm),
            if (dash.history.isEmpty && dash.auditLogs.isEmpty)
              Padding(
                padding: const EdgeInsetsDirectional.only(
                  top: AppDimensions.spaceXs,
                ),
                child: Text(l10n.caregiverNoLogs,
                    style: theme.textTheme.bodyMedium),
              )
            else ...<Widget>[
              ...dash.history.take(5).map(
                    (entry) => ListTile(
                      dense: true,
                      contentPadding: EdgeInsetsDirectional.zero,
                      leading: Icon(
                        Icons.event_available_rounded,
                        color: semantics.safe,
                      ),
                      title: Text(entry.finalStage.code),
                      subtitle:
                          Text(entry.timestamp.toLocal().toIso8601String()),
                    ),
                  ),
              ...dash.auditLogs.take(5).map(
                    (log) => ListTile(
                      dense: true,
                      contentPadding: EdgeInsetsDirectional.zero,
                      leading: Icon(
                        Icons.security_rounded,
                        color: semantics.warning,
                      ),
                      title: Text('${log.action} • ${log.actorId}'),
                      subtitle: Text(log.summary),
                    ),
                  ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ServicesHubCard extends ConsumerStatefulWidget {
  const _ServicesHubCard({
    required this.l10n,
    required this.theme,
    required this.semantics,
  });

  final AppLocalizations l10n;
  final ThemeData theme;
  final TameniSemanticColors semantics;

  @override
  ConsumerState<_ServicesHubCard> createState() => _ServicesHubCardState();
}

class _ServicesHubCardState extends ConsumerState<_ServicesHubCard> {
  bool _lockNotificationEnabled = false;
  final NativeSafetyBridge _nativeBridge = NativeSafetyBridge();

  @override
  void initState() {
    super.initState();
    _loadLockPref();
  }

  Future<void> _loadLockPref() async {
    final saved = await ref
        .read(secureStorageProvider)
        .read(key: StorageKeys.sosLockNotificationEnabled);
    if (mounted) {
      setState(() => _lockNotificationEnabled = saved == 'true');
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = widget.l10n;
    final semantics = widget.semantics;
    final items = <({
      IconData icon,
      String label,
      Color accent,
      Color badge,
      Widget screen,
    })>[
      (
        icon: Icons.radar_rounded,
        label: l10n.caregiverOpenNearbySosButton,
        accent: semantics.emergency,
        badge: semantics.emergencyContainer,
        screen: const NearbySosScreen(),
      ),
      (
        icon: Icons.notifications_outlined,
        label: l10n.caregiverOpenNotificationsButton,
        accent: semantics.warning,
        badge: semantics.warningContainer,
        screen: const NotificationsLogScreen(),
      ),
      (
        icon: Icons.phonelink_setup_rounded,
        label: l10n.caregiverOpenOemGuideButton,
        accent: semantics.safe,
        badge: semantics.safeContainer,
        screen: const AlarmPermissionsOnboardingScreen(),
      ),
      (
        icon: Icons.person_outline_rounded,
        label: l10n.caregiverOpenAccountButton,
        accent: semantics.safe,
        badge: semantics.safeContainer,
        screen: const AccountProfileScreen(),
      ),
      (
        icon: Icons.support_agent_rounded,
        label: l10n.caregiverOpenSupportButton,
        accent: semantics.warning,
        badge: semantics.warningContainer,
        screen: const SupportTicketsScreen(),
      ),
      (
        icon: Icons.volunteer_activism_rounded,
        label: l10n.caregiverOpenDonationsButton,
        accent: semantics.safe,
        badge: semantics.safeContainer,
        screen: const DonationsScreen(),
      ),
      (
        icon: Icons.help_outline_rounded,
        label: l10n.caregiverOpenOnboardingButton,
        accent: semantics.safe,
        badge: semantics.safeContainer,
        screen: const OnboardingGuideScreen(),
      ),
      (
        icon: Icons.privacy_tip_outlined,
        label: l10n.caregiverOpenPrivacyButton,
        accent: semantics.safe,
        badge: semantics.safeContainer,
        screen: const PrivacyPolicyScreen(),
      ),
    ];

    return Card(
      child: Padding(
        padding: AppDimensions.caregiverCardPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            TameniSectionHeader(
              icon: Icons.grid_view_rounded,
              title: l10n.caregiverServicesHubTitle,
            ),
            const SizedBox(height: AppDimensions.spaceSm),
            SwitchListTile(
              contentPadding: EdgeInsetsDirectional.zero,
              title: Text(l10n.caregiverLockNotificationSwitchLabel),
              value: _lockNotificationEnabled,
              onChanged: (value) async {
                setState(() => _lockNotificationEnabled = value);
                await ref.read(secureStorageProvider).write(
                      key: StorageKeys.sosLockNotificationEnabled,
                      value: value ? 'true' : 'false',
                    );
                await _nativeBridge.setSosLockNotificationEnabled(value);
              },
            ),
            const Divider(),
            const SizedBox(height: AppDimensions.spaceSm),
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: items
                  .map(
                    (item) => Padding(
                      padding: const EdgeInsetsDirectional.only(
                        bottom: AppDimensions.spaceSm,
                      ),
                      child: TameniHubActionCard(
                        icon: item.icon,
                        label: item.label,
                        accentColor: item.accent,
                        badgeColor: item.badge,
                        onTap: () => _open(context, item.screen),
                      ),
                    ),
                  )
                  .toList(growable: false),
            ),
          ],
        ),
      ),
    );
  }

  void _open(BuildContext context, Widget screen) {
    HapticFeedback.selectionClick().ignore();
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => screen),
    );
  }
}
