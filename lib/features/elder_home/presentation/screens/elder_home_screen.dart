import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tameni/core/theme/app_dimensions.dart';
import 'package:tameni/core/theme/app_theme.dart';
import 'package:tameni/core/utils/core_providers.dart';
import 'package:tameni/core/widgets/tameni_ui_components.dart';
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

/// Ultra-simple, high-contrast Elder Mode home screen with serene visual hierarchy & safe SOS.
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
            reminderStyle: engine.schedule.reminderStyle,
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
        final nextSlotTime = engine.schedule
            .nextUpcomingSlotAfter(ref.read(clockProvider)())
            .slot
            .formattedTime;

        return Scaffold(
          appBar: AppBar(
            toolbarHeight: AppDimensions.elderMinTouchTarget + AppDimensions.spaceSm,
            title: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Container(
                  padding: const EdgeInsetsDirectional.all(AppDimensions.spaceSm),
                  decoration: BoxDecoration(
                    color: semantics.safeContainer,
                    borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
                  ),
                  child: Icon(
                    Icons.health_and_safety_rounded,
                    color: semantics.safe,
                    size: AppDimensions.caregiverIconSize,
                  ),
                ),
                const SizedBox(width: AppDimensions.spaceSm),
                Flexible(
                  child: Text(
                    l10n.appTitle,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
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
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    backgroundColor: semantics.safeContainer,
                    foregroundColor: semantics.safe,
                    side: BorderSide(color: semantics.safeBorder),
                    minimumSize: const Size(
                      AppDimensions.elderMinTouchTarget,
                      AppDimensions.caregiverMinTouchTarget,
                    ),
                    padding: const EdgeInsetsDirectional.symmetric(
                      horizontal: AppDimensions.spaceMd,
                      vertical: AppDimensions.spaceSm,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.circular(AppDimensions.radiusXl),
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
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: semantics.safe,
                    ),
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
                    Container(
                      decoration: BoxDecoration(
                        color: semantics.warningContainer,
                        borderRadius:
                            BorderRadius.circular(AppDimensions.radiusLg),
                        border: Border.all(
                          color: semantics.warningBorder,
                          width: AppDimensions.borderEmphasis,
                        ),
                      ),
                      padding: AppDimensions.cardContentPadding,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          Row(
                            children: <Widget>[
                              TameniIconMedallion(
                                icon: Icons.notifications_paused_rounded,
                                iconColor: semantics.warningTextDark,
                                backgroundColor: semantics.warningHalo,
                                iconSize: AppDimensions.elderButtonIconSize,
                                innerPadding: AppDimensions.spaceSm,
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
                          ElevatedButton.icon(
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
                            icon: const Icon(Icons.tune_rounded),
                            label: Text(l10n.elderOpenPermissionsButton),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppDimensions.spaceLg),
                  ],

                  // Serene Hero Status Card
                  Container(
                    decoration: BoxDecoration(
                      color: isAcknowledged
                          ? semantics.safeContainer
                          : theme.colorScheme.surfaceContainerLowest,
                      borderRadius:
                          BorderRadius.circular(AppDimensions.radiusXl),
                      border: Border.all(
                        color: isAcknowledged
                            ? semantics.safeBorder
                            : semantics.cardBorder,
                        width: AppDimensions.borderEmphasis,
                      ),
                      boxShadow: <BoxShadow>[
                        BoxShadow(
                          color: isAcknowledged
                              ? semantics.safeShadow
                              : semantics.subtleShadow,
                          blurRadius: 18,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    padding: AppDimensions.cardContentPadding,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Center(
                          child: TameniIconMedallion(
                            icon: isAcknowledged
                                ? Icons.check_circle_rounded
                                : Icons.schedule_rounded,
                            iconColor: semantics.safe,
                            backgroundColor: isAcknowledged
                                ? theme.colorScheme.surfaceContainerLowest
                                : semantics.safeContainer,
                            haloColor: semantics.safeHalo,
                            iconSize: AppDimensions.elderStatusIconSize,
                          ),
                        ),
                        const SizedBox(height: AppDimensions.spaceMd),
                        Text(
                          isAcknowledged
                              ? l10n.statusAcknowledged
                              : l10n.statusIdle,
                          textAlign: TextAlign.center,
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
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium,
                        ),
                        const SizedBox(height: AppDimensions.spaceLg),
                        // Inset Schedule & Family Info Strip
                        Container(
                          padding: const EdgeInsetsDirectional.all(
                            AppDimensions.spaceMd,
                          ),
                          decoration: BoxDecoration(
                            color: isAcknowledged
                                ? theme.colorScheme.surfaceContainerLowest
                                : semantics.warmInset,
                            borderRadius:
                                BorderRadius.circular(AppDimensions.radiusMd),
                            border: Border.all(color: semantics.cardBorder),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: <Widget>[
                              Row(
                                children: <Widget>[
                                  Icon(
                                    Icons.alarm_rounded,
                                    color: semantics.safe,
                                  ),
                                  const SizedBox(width: AppDimensions.spaceSm),
                                  Expanded(
                                    child: Text(
                                      l10n.elderNextAlarmTime(nextSlotTime),
                                      style: theme.textTheme.titleMedium,
                                    ),
                                  ),
                                ],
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
                              const Divider(height: 1),
                              const SizedBox(height: AppDimensions.spaceSm),
                              Row(
                                children: <Widget>[
                                  Icon(
                                    pairedDisplayName != null
                                        ? Icons.verified_user_rounded
                                        : Icons.link_off_rounded,
                                    color: pairedDisplayName != null
                                        ? semantics.safe
                                        : semantics.warning,
                                  ),
                                  const SizedBox(width: AppDimensions.spaceSm),
                                  Expanded(
                                    child: Text(
                                      pairedDisplayName != null
                                          ? l10n.elderPairedWithLabel(
                                              pairedDisplayName,
                                            )
                                          : l10n.elderNotPairedLabel,
                                      style: theme.textTheme.bodySmall,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppDimensions.spaceLg),

                  // ONE Signature Primary Check-In Action Button
                  DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius:
                          BorderRadius.circular(AppDimensions.radiusLg),
                      gradient: isAcknowledged
                          ? null
                          : LinearGradient(
                              begin: AlignmentDirectional.topStart,
                              end: AlignmentDirectional.bottomEnd,
                              colors: <Color>[
                                semantics.safe,
                                semantics.safeDark,
                              ],
                            ),
                      boxShadow: isAcknowledged
                          ? null
                          : <BoxShadow>[
                              BoxShadow(
                                color: semantics.safeShadow,
                                blurRadius: 20,
                                offset: const Offset(0, 8),
                              ),
                            ],
                    ),
                    child: SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        key: const Key('elder_home_confirm_button'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: isAcknowledged
                              ? null
                              : Colors.transparent,
                          shadowColor: Colors.transparent,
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
                            Container(
                              padding: const EdgeInsetsDirectional.all(
                                AppDimensions.spaceSm,
                              ),
                              decoration: BoxDecoration(
                                color: isAcknowledged
                                    ? semantics.safeContainer
                                    : semantics.onSafe.withValues(alpha: 0.18),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                isAcknowledged
                                    ? Icons.verified_rounded
                                    : Icons.favorite_rounded,
                                size: AppDimensions.elderButtonIconSize,
                              ),
                            ),
                            const SizedBox(width: AppDimensions.spaceMd),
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
                          AppDimensions.elderMinTouchTarget +
                              AppDimensions.spaceSm,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(AppDimensions.radiusLg),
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
                          Container(
                            padding: const EdgeInsetsDirectional.all(
                              AppDimensions.spaceXs,
                            ),
                            decoration: BoxDecoration(
                              color: semantics.emergency,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.sos_rounded,
                              size: AppDimensions.caregiverIconSize,
                              color: semantics.onEmergency,
                            ),
                          ),
                          const SizedBox(width: AppDimensions.spaceMd),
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

                  // Warm Daily Reassurance Card
                  if (dailyDeed != null) ...<Widget>[
                    const SizedBox(height: AppDimensions.spaceLg),
                    Container(
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surfaceContainerLowest,
                        borderRadius:
                            BorderRadius.circular(AppDimensions.radiusLg),
                        border: Border.all(color: semantics.cardBorder),
                      ),
                      padding: AppDimensions.cardContentPadding,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          Row(
                            children: <Widget>[
                              Container(
                                padding: const EdgeInsetsDirectional.all(
                                  AppDimensions.spaceSm,
                                ),
                                decoration: BoxDecoration(
                                  color: semantics.warningContainer,
                                  borderRadius: BorderRadius.circular(
                                    AppDimensions.radiusSm,
                                  ),
                                ),
                                child: Icon(
                                  Icons.wb_sunny_rounded,
                                  color: semantics.warning,
                                ),
                              ),
                              const SizedBox(width: AppDimensions.spaceMd),
                              Expanded(
                                child: Text(
                                  dailyDeed.localizedTitle(currentLocale),
                                  style: theme.textTheme.titleMedium,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppDimensions.spaceSm),
                          Text(
                            dailyDeed.localizedBody(currentLocale),
                            style: theme.textTheme.bodyMedium,
                          ),
                        ],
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
