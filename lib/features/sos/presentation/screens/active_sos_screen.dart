import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tameni/core/theme/app_dimensions.dart';
import 'package:tameni/core/theme/app_theme.dart';
import 'package:tameni/core/utils/core_providers.dart';
import 'package:tameni/features/sos/domain/entities/active_sos_alert.dart';
import 'package:tameni/l10n/app_localizations.dart';
import 'package:url_launcher/url_launcher.dart';

/// Active SOS screen displayed during the 1-hour active distress window.
class ActiveSosScreen extends ConsumerWidget {
  const ActiveSosScreen({
    super.key,
    required this.alert,
    required this.onResolveSafe,
  });

  final ActiveSosAlert alert;
  final Future<void> Function() onResolveSafe;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final semantics = theme.extension<TameniSemanticColors>()!;
    final remaining = alert.remainingMinutes(ref.read(clockProvider)());

    return Scaffold(
      backgroundColor: semantics.emergencyContainer,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: AppDimensions.elderScreenPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Card(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppDimensions.radiusXl),
                  side: BorderSide(
                    color: semantics.emergency,
                    width: AppDimensions.borderFocus,
                  ),
                ),
                child: Padding(
                  padding: AppDimensions.cardContentPadding,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Icon(
                        Icons.emergency_share_rounded,
                        size: AppDimensions.elderWakeHeroIconSize,
                        color: semantics.emergency,
                      ),
                      const SizedBox(height: AppDimensions.spaceMd),
                      Text(
                        l10n.sosActiveTitle,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.displayMedium?.copyWith(
                          color: semantics.emergencyTextDark,
                        ),
                      ),
                      const SizedBox(height: AppDimensions.spaceSm),
                      Text(
                        l10n.sosActiveSubtitle,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyLarge,
                      ),
                      const SizedBox(height: AppDimensions.spaceMd),
                      Text(
                        l10n.sosActiveRemainingMinutes(remaining),
                        textAlign: TextAlign.center,
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: semantics.emergency,
                        ),
                      ),
                      if (alert.broadcastToNearby) ...<Widget>[
                        const SizedBox(height: AppDimensions.spaceSm),
                        Chip(
                          avatar: Icon(
                            Icons.radar_rounded,
                            color: semantics.emergency,
                          ),
                          label: Text(l10n.sosActiveNearbyBroadcastBadge),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppDimensions.spaceLg),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  key: const Key('sos_active_resolve_safe_button'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: semantics.safe,
                    foregroundColor: semantics.onSafe,
                    minimumSize: const Size(
                      double.infinity,
                      AppDimensions.elderPrimaryButtonPreferredHeight,
                    ),
                  ),
                  onPressed: () async {
                    HapticFeedback.heavyImpact().ignore();
                    await onResolveSafe();
                  },
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: <Widget>[
                      const Icon(
                        Icons.verified_user_rounded,
                        size: AppDimensions.elderButtonIconSize,
                      ),
                      const SizedBox(width: AppDimensions.spaceSm),
                      Flexible(
                        child: Text(
                          l10n.sosActiveResolveButton,
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppDimensions.minInteractiveSpacing),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(
                    double.infinity,
                    AppDimensions.elderMinTouchTarget,
                  ),
                ),
                onPressed: () async {
                  HapticFeedback.selectionClick().ignore();
                  final uri = Uri(scheme: 'tel', path: '122');
                  if (await canLaunchUrl(uri)) {
                    await launchUrl(uri);
                  }
                },
                icon: Icon(Icons.local_police_rounded, color: semantics.emergency),
                label: Text(l10n.sosCallEmergencyPoliceButton),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
