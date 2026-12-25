import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:tameni/core/theme/app_dimensions.dart';
import 'package:tameni/core/theme/app_theme.dart';
import 'package:tameni/l10n/app_localizations.dart';

/// Senior-friendly warning shown when device clock drifts > 2 minutes from server UTC.
class ClockWarningScreen extends StatelessWidget {
  const ClockWarningScreen({
    super.key,
    required this.driftMinutes,
    required this.onRecheck,
    required this.onContinueAnyway,
  });

  final int driftMinutes;
  final VoidCallback onRecheck;
  final VoidCallback onContinueAnyway;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final semantics = theme.extension<TameniSemanticColors>()!;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: AppDimensions.elderScreenPadding,
            child: Card(
              child: Padding(
                padding: AppDimensions.cardContentPadding,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Icon(
                      Icons.schedule_rounded,
                      size: AppDimensions.elderWakeHeroIconSize,
                      color: semantics.warning,
                    ),
                    const SizedBox(height: AppDimensions.spaceLg),
                    Text(
                      l10n.appGateClockWarningTitle,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.displayMedium?.copyWith(
                        color: semantics.warningTextDark,
                      ),
                    ),
                    const SizedBox(height: AppDimensions.spaceMd),
                    Text(
                      l10n.appGateClockWarningBody(driftMinutes),
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyLarge,
                    ),
                    const SizedBox(height: AppDimensions.spaceXl),
                    ConstrainedBox(
                      constraints: const BoxConstraints(
                        minHeight: AppDimensions.elderMinTouchTarget,
                      ),
                      child: ElevatedButton.icon(
                        key: const Key('app_gate_clock_recheck_button'),
                        onPressed: () {
                          HapticFeedback.heavyImpact();
                          onRecheck();
                        },
                        icon: const Icon(Icons.refresh_rounded),
                        label: Text(l10n.appGateRecheckButton),
                      ),
                    ),
                    const SizedBox(height: AppDimensions.minInteractiveSpacing),
                    ConstrainedBox(
                      constraints: const BoxConstraints(
                        minHeight: AppDimensions.elderMinTouchTarget,
                      ),
                      child: OutlinedButton(
                        key: const Key('app_gate_clock_continue_button'),
                        onPressed: () {
                          HapticFeedback.selectionClick();
                          onContinueAnyway();
                        },
                        child: Text(l10n.appGateContinueAnywayButton),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
