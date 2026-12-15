import 'package:flutter/material.dart';
import 'package:tameni/core/theme/app_dimensions.dart';
import 'package:tameni/core/theme/app_theme.dart';
import 'package:tameni/features/alarm_engine/domain/entities/check_in_cycle.dart';
import 'package:tameni/features/alarm_engine/domain/entities/escalation_stage.dart';
import 'package:tameni/l10n/app_localizations.dart';

/// Full-screen, zero-clutter wake UI shown during active alarm and escalation stages.
class FullScreenAlarmWakeScreen extends StatelessWidget {
  const FullScreenAlarmWakeScreen({
    super.key,
    required this.cycle,
    required this.onConfirmSafe,
  });

  final CheckInCycle cycle;
  final Future<void> Function() onConfirmSafe;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final semantics = theme.extension<TameniSemanticColors>()!;
    final stageStyle = _resolveStagePresentation(
      stage: cycle.currentStage,
      l10n: l10n,
      semantics: semantics,
    );

    return Scaffold(
      backgroundColor: stageStyle.surfaceColor,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: AppDimensions.elderScreenPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: Container(
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: AppDimensions.spaceMd,
                    vertical: AppDimensions.spaceSm,
                  ),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerLowest,
                    borderRadius: BorderRadius.circular(
                      AppDimensions.statusBadgeRadius,
                    ),
                    border: Border.all(
                      color: stageStyle.borderColor,
                      width: AppDimensions.borderEmphasis,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Icon(
                        Icons.offline_bolt_rounded,
                        size: AppDimensions.caregiverIconSize,
                        color: semantics.safe,
                      ),
                      const SizedBox(width: AppDimensions.spaceSm),
                      Flexible(
                        child: Text(
                          l10n.wakeOfflineBadge,
                          style: theme.textTheme.labelMedium,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppDimensions.spaceXl),
              Card(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppDimensions.radiusXl),
                  side: BorderSide(
                    color: stageStyle.borderColor,
                    width: AppDimensions.borderFocus,
                  ),
                ),
                child: Padding(
                  padding: AppDimensions.cardContentPadding,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Center(
                        child: Icon(
                          stageStyle.icon,
                          size: AppDimensions.elderWakeHeroIconSize,
                          color: stageStyle.accentColor,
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
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppDimensions.spaceXl),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  key: const Key('elder_wake_confirm_button'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: semantics.safe,
                    foregroundColor: semantics.onSafe,
                    minimumSize: const Size(
                      double.infinity,
                      AppDimensions.elderPrimaryButtonMaxHeight,
                    ),
                  ),
                  onPressed: () async {
                    await onConfirmSafe();
                  },
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: <Widget>[
                      const Icon(
                        Icons.check_circle_rounded,
                        size: AppDimensions.elderButtonIconSize,
                      ),
                      const SizedBox(width: AppDimensions.spaceSm),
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
  }) {
    switch (stage) {
      case EscalationStage.stage1Gentle:
        return _StagePresentation(
          icon: Icons.wb_sunny_rounded,
          headline: l10n.statusStage1Gentle,
          subtitle: l10n.wakeStage1Subtitle,
          surfaceColor: semantics.safeContainer,
          borderColor: semantics.safeBorder,
          accentColor: semantics.safe,
          headlineColor: semantics.safe,
        );
      case EscalationStage.stage2Reminder:
        return _StagePresentation(
          icon: Icons.notifications_active_rounded,
          headline: l10n.statusStage2Reminder,
          subtitle: l10n.wakeStage2Subtitle,
          surfaceColor: semantics.warningContainer,
          borderColor: semantics.warningBorder,
          accentColor: semantics.warning,
          headlineColor: semantics.warningTextDark,
        );
      case EscalationStage.stage3Urgent:
        return _StagePresentation(
          icon: Icons.warning_amber_rounded,
          headline: l10n.statusStage3Urgent,
          subtitle: l10n.wakeStage3Subtitle,
          surfaceColor: semantics.emergencyContainer,
          borderColor: semantics.emergencyBorder,
          accentColor: semantics.emergency,
          headlineColor: semantics.emergencyTextDark,
        );
      case EscalationStage.escalatedEmergency:
        return _StagePresentation(
          icon: Icons.sos_rounded,
          headline: l10n.statusEscalatedEmergency,
          subtitle: l10n.wakeEmergencySubtitle,
          surfaceColor: semantics.emergencyContainer,
          borderColor: semantics.emergency,
          accentColor: semantics.emergency,
          headlineColor: semantics.emergencyTextDark,
        );
      case EscalationStage.idle:
      case EscalationStage.acknowledged:
        return _StagePresentation(
          icon: Icons.verified_user_rounded,
          headline: l10n.statusAcknowledged,
          subtitle: l10n.elderAcknowledgedDescription,
          surfaceColor: semantics.safeContainer,
          borderColor: semantics.safeBorder,
          accentColor: semantics.safe,
          headlineColor: semantics.safe,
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
    required this.borderColor,
    required this.accentColor,
    required this.headlineColor,
  });

  final IconData icon;
  final String headline;
  final String subtitle;
  final Color surfaceColor;
  final Color borderColor;
  final Color accentColor;
  final Color headlineColor;
}
