import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tameni/core/theme/app_dimensions.dart';
import 'package:tameni/core/theme/app_theme.dart';
import 'package:tameni/core/utils/core_providers.dart';
import 'package:tameni/features/alarm_engine/domain/entities/escalation_stage.dart';
import 'package:tameni/features/alarm_engine/presentation/providers/alarm_engine_providers.dart';
import 'package:tameni/features/alarm_engine/presentation/screens/alarm_permissions_onboarding_screen.dart';
import 'package:tameni/features/alarm_engine/presentation/screens/full_screen_alarm_wake_screen.dart';
import 'package:tameni/features/extras/presentation/providers/extras_providers.dart';
import 'package:tameni/features/extras/presentation/screens/onboarding_guide_screen.dart';
import 'package:tameni/features/pairing/presentation/providers/pairing_providers.dart';
import 'package:tameni/features/pairing/presentation/screens/pairing_screen.dart';
import 'package:tameni/features/sos/presentation/providers/sos_providers.dart';
import 'package:tameni/features/sos/presentation/screens/active_sos_screen.dart';
import 'package:tameni/features/sos/presentation/widgets/sos_countdown_sheet.dart';
import 'package:tameni/l10n/app_localizations.dart';

/// Ultra-simple, high-contrast Elder Mode home screen with clear primary check-in & safe SOS.
class ElderHomeScreen extends ConsumerWidget {
  const ElderHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final semantics = theme.extension<TameniSemanticColors>()!;
    final engineAsync = ref.watch(alarmEngineProvider);
    final pairingAsync = ref.watch(pairingControllerProvider);
    final sosState = ref.watch(sosControllerProvider).valueOrNull;
    final dailyDeed = ref.watch(dailyDeedProvider).valueOrNull;

    // Active SOS takes immediate priority with huge green resolution button.
    final activeSos = sosState?.activeSos;
    if (activeSos != null) {
      return ActiveSosScreen(
        alert: activeSos,
        onResolveSafe: () =>
            ref.read(sosControllerProvider.notifier).resolveActiveSos(),
      );
    }

    return engineAsync.when(
      loading: () => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (error, _) => Scaffold(
        appBar: AppBar(title: Text(l10n.appTitle)),
        body: Center(
          child: Padding(
            padding: AppDimensions.elderScreenPadding,
            child: Text(error.toString(), style: theme.textTheme.bodyMedium),
          ),
        ),
      ),
      data: (engine) {
        final notifier = ref.read(alarmEngineProvider.notifier);

        // Active alarm or escalation stages occupy the full wake screen immediately.
        if (engine.cycle.currentStage.canBeAcknowledged) {
          return FullScreenAlarmWakeScreen(
            cycle: engine.cycle,
            onConfirmSafe: notifier.confirmSafeFromAlarm,
          );
        }

        final isAcknowledged =
            engine.cycle.currentStage == EscalationStage.acknowledged;
        final pairingState = pairingAsync.valueOrNull;
        final pairedSession = pairingState?.pairedSession;
        final linkedNames =
            pairingState?.linkedCaregiverNames ?? const <String>[];
        final pairedDisplayName = linkedNames.isNotEmpty
            ? linkedNames.join('، ')
            : (pairedSession != null && pairedSession.isVerified
                ? pairedSession.caregiverName
                : null);
        final currentLocale = Localizations.localeOf(context);

        return Scaffold(
          appBar: AppBar(
            title: Text(l10n.appTitle),
            leading: IconButton(
              tooltip: l10n.onboardingScreenTitle,
              onPressed: () {
                HapticFeedback.selectionClick().ignore();
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const OnboardingGuideScreen(),
                  ),
                );
              },
              icon: Icon(Icons.help_outline_rounded, color: semantics.safe),
            ),
            actions: <Widget>[
              Padding(
                padding:
                    const EdgeInsetsDirectional.only(end: AppDimensions.spaceSm),
                child: TextButton.icon(
                  style: TextButton.styleFrom(
                    minimumSize: const Size(
                      AppDimensions.elderMinTouchTarget,
                      AppDimensions.elderMinTouchTarget,
                    ),
                  ),
                  onPressed: () {
                    HapticFeedback.selectionClick().ignore();
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const PairingScreen(),
                      ),
                    );
                  },
                  icon: Icon(
                    Icons.family_restroom_rounded,
                    color: semantics.safe,
                  ),
                  label: Text(
                    l10n.elderFamilyButton,
                    style: theme.textTheme.titleMedium,
                  ),
                ),
              ),
            ],
          ),
          body: SafeArea(
            child: SingleChildScrollView(
              padding: AppDimensions.elderScreenPadding,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  if (!engine.permissions.isAllGranted) ...<Widget>[
                    Card(
                      color: semantics.warningContainer,
                      shape: RoundedRectangleBorder(
                        borderRadius:
                            BorderRadius.circular(AppDimensions.radiusLg),
                        side: BorderSide(
                          color: semantics.warningBorder,
                          width: AppDimensions.borderEmphasis,
                        ),
                      ),
                      child: Padding(
                        padding: AppDimensions.cardContentPadding,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            Row(
                              children: <Widget>[
                                Icon(
                                  Icons.notifications_paused_rounded,
                                  size: AppDimensions.elderButtonIconSize,
                                  color: semantics.warningTextDark,
                                ),
                                const SizedBox(width: AppDimensions.spaceMd),
                                Expanded(
                                  child: Text(
                                    l10n.elderPermissionWarningTitle,
                                    style: theme.textTheme.titleLarge?.copyWith(
                                      color: semantics.warningTextDark,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppDimensions.spaceSm),
                            Text(
                              l10n.elderPermissionWarningBody,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: semantics.warningTextDark,
                              ),
                            ),
                            const SizedBox(height: AppDimensions.spaceMd),
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: semantics.warning,
                                foregroundColor: semantics.onWarning,
                                minimumSize: const Size(
                                  double.infinity,
                                  AppDimensions.elderMinTouchTarget,
                                ),
                              ),
                              onPressed: () {
                                HapticFeedback.selectionClick().ignore();
                                Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) =>
                                        const AlarmPermissionsOnboardingScreen(),
                                  ),
                                );
                              },
                              child: Text(l10n.elderOpenPermissionsButton),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: AppDimensions.spaceMd),
                  ],

                  // Primary Status Card
                  Card(
                    color: isAcknowledged
                        ? semantics.safeContainer
                        : theme.colorScheme.surfaceContainerLowest,
                    shape: RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.circular(AppDimensions.radiusLg),
                      side: BorderSide(
                        color: isAcknowledged
                            ? semantics.safeBorder
                            : semantics.cardBorder,
                        width: AppDimensions.borderEmphasis,
                      ),
                    ),
                    child: Padding(
                      padding: AppDimensions.cardContentPadding,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: Icon(
                              isAcknowledged
                                  ? Icons.check_circle_rounded
                                  : Icons.schedule_rounded,
                              size: AppDimensions.elderStatusIconSize,
                              color: semantics.safe,
                            ),
                          ),
                          const SizedBox(height: AppDimensions.spaceMd),
                          Text(
                            isAcknowledged
                                ? l10n.statusAcknowledged
                                : l10n.statusIdle,
                            style: theme.textTheme.headlineLarge?.copyWith(
                              color: isAcknowledged
                                  ? semantics.safe
                                  : theme.colorScheme.onSurface,
                            ),
                          ),
                          const SizedBox(height: AppDimensions.spaceSm),
                          Text(
                            isAcknowledged
                                ? l10n.elderAcknowledgedDescription
                                : l10n.elderIdleDescription,
                            style: theme.textTheme.bodyMedium,
                          ),
                          const SizedBox(height: AppDimensions.spaceMd),
                          Text(
                            l10n.elderNextAlarmTime(
                              engine.schedule
                                  .nextUpcomingSlotAfter(
                                    ref.read(clockProvider)(),
                                  )
                                  .slot
                                  .formattedTime,
                            ),
                            style: theme.textTheme.titleMedium,
                          ),
                          if (engine.schedule.slots.length > 1) ...<Widget>[
                            const SizedBox(height: AppDimensions.spaceXs),
                            Text(
                              l10n.elderDailySlotsBadge(
                                engine.schedule.formattedAllSlots,
                              ),
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                          const SizedBox(height: AppDimensions.spaceSm),
                          Text(
                            pairedDisplayName != null
                                ? l10n.elderPairedWithLabel(pairedDisplayName)
                                : l10n.elderNotPairedLabel,
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: AppDimensions.spaceLg),

                  // ONE Clear Primary Action Button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      key: const Key('elder_home_confirm_button'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: semantics.safe,
                        foregroundColor: semantics.onSafe,
                        minimumSize: const Size(
                          double.infinity,
                          AppDimensions.elderPrimaryButtonPreferredHeight,
                        ),
                      ),
                      onPressed: isAcknowledged
                          ? null
                          : () async {
                              await notifier.confirmSafeProactively();
                              if (!context.mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    l10n.elderCheckInConfirmedSnackbar,
                                  ),
                                ),
                              );
                            },
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: <Widget>[
                          Icon(
                            isAcknowledged
                                ? Icons.verified_rounded
                                : Icons.favorite_rounded,
                            size: AppDimensions.elderButtonIconSize,
                          ),
                          const SizedBox(width: AppDimensions.spaceSm),
                          Flexible(
                            child: Text(
                              isAcknowledged
                                  ? l10n.elderConfirmedReassuranceButton
                                  : l10n.elderConfirmNowPrimaryButton,
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: AppDimensions.spaceLg),

                  // Separated Emergency SOS Button (protected by 3-second cancellable countdown)
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      key: const Key('elder_home_sos_button'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: semantics.emergencyTextDark,
                        backgroundColor: semantics.emergencyContainer,
                        side: BorderSide(
                          color: semantics.emergency,
                          width: AppDimensions.borderEmphasis,
                        ),
                        minimumSize: const Size(
                          double.infinity,
                          AppDimensions.elderMinTouchTarget,
                        ),
                      ),
                      onPressed: () async {
                        HapticFeedback.heavyImpact().ignore();
                        final confirmed = await SosCountdownSheet.show(context);
                        if (!confirmed || !context.mounted) return;
                        final outcome = await ref
                            .read(sosControllerProvider.notifier)
                            .triggerInstantSos(source: 'app');
                        if (!context.mounted) return;
                        if (outcome == SosTriggerOutcome.quotaExceeded) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(l10n.sosQuotaExceededMsg)),
                          );
                        }
                      },
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: <Widget>[
                          Icon(
                            Icons.sos_rounded,
                            size: AppDimensions.elderButtonIconSize,
                            color: semantics.emergency,
                          ),
                          const SizedBox(width: AppDimensions.spaceSm),
                          Flexible(
                            child: Text(
                              l10n.elderSosButtonLabel,
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (dailyDeed != null) ...<Widget>[
                    const SizedBox(height: AppDimensions.spaceLg),
                    Card(
                      child: Padding(
                        padding: AppDimensions.caregiverCardPadding,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            Row(
                              children: <Widget>[
                                Icon(
                                  Icons.wb_sunny_outlined,
                                  color: semantics.warning,
                                ),
                                const SizedBox(width: AppDimensions.spaceSm),
                                Expanded(
                                  child: Text(
                                    dailyDeed.localizedTitle(currentLocale),
                                    style: theme.textTheme.titleMedium,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppDimensions.spaceXs),
                            Text(
                              dailyDeed.localizedBody(currentLocale),
                              style: theme.textTheme.bodyMedium,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
