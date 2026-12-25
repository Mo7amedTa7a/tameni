import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tameni/core/theme/app_dimensions.dart';
import 'package:tameni/core/theme/app_theme.dart';
import 'package:tameni/core/utils/core_providers.dart';
import 'package:tameni/core/widgets/tameni_ui_components.dart';
import 'package:tameni/features/alarm_engine/domain/entities/check_in_cycle.dart';
import 'package:tameni/features/alarm_engine/domain/entities/escalation_stage.dart';
import 'package:tameni/features/alarm_engine/domain/entities/reminder_style.dart';
import 'package:tameni/l10n/app_localizations.dart';

/// Full-screen wake UI supporting both Fake Incoming Call and Notification alert modes.
class FullScreenAlarmWakeScreen extends ConsumerWidget {
  const FullScreenAlarmWakeScreen({
    super.key,
    required this.cycle,
    required this.onConfirmSafe,
    this.reminderStyle = ReminderStyle.fullScreenCall,
    this.onReturnToDashboard,
  });

  final CheckInCycle cycle;
  final Future<void> Function() onConfirmSafe;
  final ReminderStyle reminderStyle;
  final VoidCallback? onReturnToDashboard;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final semantics = theme.extension<TameniSemanticColors>()!;
    final isFakeCall = reminderStyle == ReminderStyle.fullScreenCall;
    final nowLocal = ref.read(clockProvider)().toLocal();
    final nowUtc = nowLocal.toUtc();
    final hh = nowLocal.hour.toString().padLeft(2, '0');
    final mm = nowLocal.minute.toString().padLeft(2, '0');
    final remaining = cycle.nextEscalationAt?.toUtc().difference(nowUtc);
    final remainingMinutes = remaining != null && !remaining.isNegative
        ? (remaining.inMinutes + (remaining.inSeconds % 60 > 0 ? 1 : 0))
        : 0;
    final stageStyle = _resolveStagePresentation(
      stage: cycle.currentStage,
      l10n: l10n,
      semantics: semantics,
      isFakeCall: isFakeCall,
    );

    return Scaffold(
      backgroundColor: stageStyle.surfaceColor,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: AppDimensions.elderScreenPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              // Top Clock + Offline Ready Row
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: AppDimensions.spaceSm,
                runSpacing: AppDimensions.spaceSm,
                children: <Widget>[
                  TameniStatusPill(
                    icon: Icons.offline_bolt_rounded,
                    label: l10n.wakeOfflineBadge,
                    foregroundColor: semantics.safe,
                    backgroundColor: theme.colorScheme.surfaceContainerLowest,
                    borderColor: stageStyle.borderColor,
                  ),
                  TameniStatusPill(
                    icon: Icons.access_time_filled_rounded,
                    label: '$hh:$mm',
                    foregroundColor: stageStyle.headlineColor,
                    backgroundColor: theme.colorScheme.surfaceContainerLowest,
                    borderColor: stageStyle.borderColor,
                  ),
                ],
              ),
              if (onReturnToDashboard != null) ...<Widget>[
                const SizedBox(height: AppDimensions.spaceSm),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton.icon(
                    onPressed: onReturnToDashboard,
                    icon: const Icon(Icons.dashboard_outlined),
                    label: Text(l10n.wakeReturnToDashboardButton),
                  ),
                ),
              ],
              const SizedBox(height: AppDimensions.spaceLg),

              // Centerpiece Fake-Call / Alarm Halo Card
              Container(
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerLowest,
                  borderRadius: BorderRadius.circular(AppDimensions.radiusXl),
                  border: Border.all(
                    color: stageStyle.borderColor,
                    width: AppDimensions.borderFocus,
                  ),
                  boxShadow: <BoxShadow>[
                    BoxShadow(
                      color: stageStyle.shadowColor,
                      blurRadius: 24,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                padding: AppDimensions.cardContentPadding,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    if (isFakeCall) ...<Widget>[
                      Center(
                        child: TameniStatusPill(
                          icon: Icons.ring_volume_rounded,
                          label: l10n.wakeIncomingCallBadge,
                          foregroundColor: stageStyle.headlineColor,
                          backgroundColor: stageStyle.surfaceColor,
                          borderColor: stageStyle.borderColor,
                          textStyle: theme.textTheme.titleSmall,
                        ),
                      ),
                      const SizedBox(height: AppDimensions.spaceLg),
                    ],
                    Center(
                      child: Container(
                        padding: const EdgeInsetsDirectional.all(
                          AppDimensions.spaceSm,
                        ),
                        decoration: BoxDecoration(
                          color: stageStyle.surfaceColor,
                          shape: BoxShape.circle,
                        ),
                        child: TameniIconMedallion(
                          icon: stageStyle.icon,
                          iconColor: stageStyle.accentColor,
                          backgroundColor: stageStyle.haloColor,
                          haloColor: stageStyle.surfaceColor,
                          iconSize: AppDimensions.elderWakeHeroIconSize,
                          innerPadding: AppDimensions.spaceLg,
                          haloPadding: AppDimensions.spaceSm,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppDimensions.spaceLg),
                    Text(
                      stageStyle.headline,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.displayMedium?.copyWith(
                        color: stageStyle.headlineColor,
                      ),
                    ),
                    const SizedBox(height: AppDimensions.spaceMd),
                    Text(
                      stageStyle.subtitle,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyLarge,
                    ),
                    if (cycle.nextEscalationAt != null &&
                        remainingMinutes > 0) ...<Widget>[
                      const SizedBox(height: AppDimensions.spaceLg),
                      Center(
                        child: TameniStatusPill(
                          icon: Icons.hourglass_bottom_rounded,
                          label: l10n.wakeCountdownMinutesRemaining(
                            remainingMinutes,
                          ),
                          foregroundColor: stageStyle.headlineColor,
                          backgroundColor: stageStyle.surfaceColor,
                          borderColor: stageStyle.borderColor,
                          textStyle: theme.textTheme.titleSmall,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: AppDimensions.spaceXl),

              // Massive Signature Answer / Confirmation Button (120dp tall)
              DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppDimensions.radiusXl),
                  gradient: LinearGradient(
                    begin: AlignmentDirectional.topStart,
                    end: AlignmentDirectional.bottomEnd,
                    colors: <Color>[semantics.safe, semantics.safeDark],
                  ),
                  boxShadow: <BoxShadow>[
                    BoxShadow(
                      color: semantics.safeShadow,
                      blurRadius: 24,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    key: const Key('elder_wake_confirm_button'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      foregroundColor: semantics.onSafe,
                      minimumSize: const Size(
                        double.infinity,
                        AppDimensions.elderPrimaryButtonMaxHeight,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius:
                            BorderRadius.circular(AppDimensions.radiusXl),
                      ),
                    ),
                    onPressed: () async {
                      await onConfirmSafe();
                    },
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        Container(
                          padding: const EdgeInsetsDirectional.all(
                            AppDimensions.spaceSm,
                          ),
                          decoration: BoxDecoration(
                            color: semantics.onSafe.withValues(alpha: 0.2),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            isFakeCall
                                ? Icons.call_rounded
                                : Icons.check_circle_rounded,
                            size: AppDimensions.elderButtonIconSize,
                          ),
                        ),
                        const SizedBox(width: AppDimensions.spaceMd),
                        Flexible(
                          child: Text(
                            l10n.elderConfirmNowPrimaryButton,
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  _StagePresentation _resolveStagePresentation({
    required EscalationStage stage,
    required AppLocalizations l10n,
    required TameniSemanticColors semantics,
    required bool isFakeCall,
  }) {
    switch (stage) {
      case EscalationStage.stage1Gentle:
        return _StagePresentation(
          icon: isFakeCall ? Icons.phone_in_talk_rounded : Icons.wb_sunny_rounded,
          headline: l10n.statusStage1Gentle,
          subtitle: l10n.wakeStage1Subtitle,
          surfaceColor: semantics.safeContainer,
          haloColor: semantics.safeHalo,
          borderColor: semantics.safeBorder,
          accentColor: semantics.safe,
          headlineColor: semantics.safe,
          shadowColor: semantics.safeShadow,
        );
      case EscalationStage.stage2Reminder:
        return _StagePresentation(
          icon: isFakeCall
              ? Icons.ring_volume_rounded
              : Icons.notifications_active_rounded,
          headline: l10n.statusStage2Reminder,
          subtitle: l10n.wakeStage2Subtitle,
          surfaceColor: semantics.warningContainer,
          haloColor: semantics.warningHalo,
          borderColor: semantics.warningBorder,
          accentColor: semantics.warning,
          headlineColor: semantics.warningTextDark,
          shadowColor: semantics.subtleShadow,
        );
      case EscalationStage.stage3Urgent:
        return _StagePresentation(
          icon: Icons.warning_amber_rounded,
          headline: l10n.statusStage3Urgent,
          subtitle: l10n.wakeStage3Subtitle,
          surfaceColor: semantics.emergencyContainer,
          haloColor: semantics.emergencyHalo,
          borderColor: semantics.emergencyBorder,
          accentColor: semantics.emergency,
          headlineColor: semantics.emergencyTextDark,
          shadowColor: semantics.emergencyShadow,
        );
      case EscalationStage.escalatedEmergency:
        return _StagePresentation(
          icon: Icons.sos_rounded,
          headline: l10n.statusEscalatedEmergency,
          subtitle: l10n.wakeEmergencySubtitle,
          surfaceColor: semantics.emergencyContainer,
          haloColor: semantics.emergencyHalo,
          borderColor: semantics.emergency,
          accentColor: semantics.emergency,
          headlineColor: semantics.emergencyTextDark,
          shadowColor: semantics.emergencyShadow,
        );
      case EscalationStage.idle:
      case EscalationStage.acknowledged:
        return _StagePresentation(
          icon: Icons.verified_user_rounded,
          headline: l10n.statusAcknowledged,
          subtitle: l10n.elderAcknowledgedDescription,
          surfaceColor: semantics.safeContainer,
          haloColor: semantics.safeHalo,
          borderColor: semantics.safeBorder,
          accentColor: semantics.safe,
          headlineColor: semantics.safe,
          shadowColor: semantics.safeShadow,
        );
    }
  }
}

class _StagePresentation {
  const _StagePresentation({
    required this.icon,
    required this.headline,
    required this.subtitle,
    required this.surfaceColor,
    required this.haloColor,
    required this.borderColor,
    required this.accentColor,
    required this.headlineColor,
    required this.shadowColor,
  });

  final IconData icon;
  final String headline;
  final String subtitle;
  final Color surfaceColor;
  final Color haloColor;
  final Color borderColor;
  final Color accentColor;
  final Color headlineColor;
  final Color shadowColor;
}
