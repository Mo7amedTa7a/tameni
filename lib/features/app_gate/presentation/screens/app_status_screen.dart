import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:tameni/core/theme/app_dimensions.dart';
import 'package:tameni/core/theme/app_theme.dart';
import 'package:tameni/features/app_gate/domain/entities/app_status_info.dart';
import 'package:tameni/l10n/app_localizations.dart';

/// Displays server maintenance notice or mandatory update notice with offline safety fallback.
class AppStatusScreen extends StatelessWidget {
  const AppStatusScreen({
    super.key,
    required this.status,
    required this.onRetry,
    required this.onContinueOffline,
  });

  final AppStatusInfo status;
  final VoidCallback onRetry;
  final VoidCallback onContinueOffline;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final semantics = theme.extension<TameniSemanticColors>()!;

    final isMaintenance = status.isMaintenanceMode;
    final title = isMaintenance
        ? l10n.appGateMaintenanceTitle
        : l10n.appGateUpdateRequiredTitle;
    final body = isMaintenance
        ? (status.maintenanceMessage.isNotEmpty
            ? status.maintenanceMessage
            : l10n.appGateMaintenanceDefaultBody)
        : l10n.appGateUpdateRequiredBody(
            status.minSupportedVersion,
            status.latestAppVersion,
          );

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
                      isMaintenance
                          ? Icons.build_circle_outlined
                          : Icons.system_update_rounded,
                      size: AppDimensions.elderWakeHeroIconSize,
                      color: semantics.warning,
                    ),
                    const SizedBox(height: AppDimensions.spaceLg),
                    Text(
                      title,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.displayMedium,
                    ),
                    const SizedBox(height: AppDimensions.spaceMd),
                    Text(
                      body,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyLarge,
                    ),
                    const SizedBox(height: AppDimensions.spaceXl),
                    ConstrainedBox(
                      constraints: const BoxConstraints(
                        minHeight: AppDimensions.elderMinTouchTarget,
                      ),
                      child: ElevatedButton.icon(
                        key: const Key('app_gate_status_retry_button'),
                        onPressed: () {
                          HapticFeedback.heavyImpact();
                          onRetry();
                        },
                        icon: const Icon(Icons.refresh_rounded),
                        label: Text(l10n.appGateRecheckButton),
                      ),
                    ),
                    if (isMaintenance) ...<Widget>[
                      const SizedBox(
                        height: AppDimensions.minInteractiveSpacing,
                      ),
                      ConstrainedBox(
                        constraints: const BoxConstraints(
                          minHeight: AppDimensions.elderMinTouchTarget,
                        ),
                        child: OutlinedButton(
                          key: const Key('app_gate_status_offline_button'),
                          onPressed: () {
                            HapticFeedback.selectionClick();
                            onContinueOffline();
                          },
                          child: Text(l10n.appGateContinueOfflineButton),
                        ),
                      ),
                    ],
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
