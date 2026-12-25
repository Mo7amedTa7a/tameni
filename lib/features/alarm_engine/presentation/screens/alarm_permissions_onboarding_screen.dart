import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tameni/core/theme/app_dimensions.dart';
import 'package:tameni/core/theme/app_theme.dart';
import 'package:tameni/features/alarm_engine/presentation/providers/alarm_engine_providers.dart';
import 'package:tameni/l10n/app_localizations.dart';

/// Guided onboarding check for Notifications, Exact Alarm, and Battery Optimization.
class AlarmPermissionsOnboardingScreen extends ConsumerWidget {
  const AlarmPermissionsOnboardingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final semantics = theme.extension<TameniSemanticColors>()!;
    final engineAsync = ref.watch(alarmEngineProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.permissionsScreenTitle),
        leadingWidth: AppDimensions.elderMinTouchTarget,
      ),
      body: SafeArea(
        child: engineAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => Center(
            child: Padding(
              padding: AppDimensions.elderScreenPadding,
              child: Text(error.toString(), style: theme.textTheme.bodyMedium),
            ),
          ),
          data: (state) {
            final perms = state.permissions;
            final notifier = ref.read(alarmEngineProvider.notifier);

            return SingleChildScrollView(
              padding: AppDimensions.elderScreenPadding,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Text(
                    l10n.permissionsScreenSubtitle,
                    style: theme.textTheme.bodyLarge,
                  ),
                  const SizedBox(height: AppDimensions.spaceLg),
                  _PermissionTileCard(
                    icon: Icons.notifications_active_rounded,
                    title: l10n.permissionNotificationsTitle,
                    description: l10n.permissionNotificationsDesc,
                    isGranted: perms.notificationsGranted,
                    semantics: semantics,
                    l10n: l10n,
                    onEnable: notifier.requestNotifications,
                  ),
                  const SizedBox(height: AppDimensions.spaceMd),
                  _PermissionTileCard(
                    icon: Icons.alarm_on_rounded,
                    title: l10n.permissionExactAlarmTitle,
                    description: l10n.permissionExactAlarmDesc,
                    isGranted: perms.exactAlarmGranted,
                    semantics: semantics,
                    l10n: l10n,
                    onEnable: notifier.requestExactAlarm,
                  ),
                  const SizedBox(height: AppDimensions.spaceMd),
                  _PermissionTileCard(
                    icon: Icons.battery_saver_rounded,
                    title: l10n.permissionBatteryTitle,
                    description: l10n.permissionBatteryDesc,
                    isGranted: perms.batteryOptimizationIgnored,
                    semantics: semantics,
                    l10n: l10n,
                    onEnable: notifier.requestBatteryExemption,
                  ),
                  const SizedBox(height: AppDimensions.spaceLg),
                  Card(
                    child: Padding(
                      padding: AppDimensions.cardContentPadding,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          Row(
                            children: <Widget>[
                              Icon(
                                Icons.phonelink_setup_rounded,
                                size: AppDimensions.elderButtonIconSize,
                                color: semantics.safe,
                              ),
                              const SizedBox(width: AppDimensions.spaceMd),
                              Expanded(
                                child: Text(
                                  l10n.oemGuideTitle,
                                  style: theme.textTheme.titleLarge,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppDimensions.spaceSm),
                          Text(
                            l10n.oemGuideSubtitle,
                            style: theme.textTheme.bodyMedium,
                          ),
                          const SizedBox(height: AppDimensions.spaceMd),
                          _OemStepTile(
                            brand: l10n.oemHuaweiTitle,
                            instructions: l10n.oemHuaweiSteps,
                            theme: theme,
                          ),
                          const Divider(),
                          _OemStepTile(
                            brand: l10n.oemXiaomiTitle,
                            instructions: l10n.oemXiaomiSteps,
                            theme: theme,
                          ),
                          const Divider(),
                          _OemStepTile(
                            brand: l10n.oemOppoVivoTitle,
                            instructions: l10n.oemOppoVivoSteps,
                            theme: theme,
                          ),
                          const Divider(),
                          _OemStepTile(
                            brand: l10n.oemSamsungTitle,
                            instructions: l10n.oemSamsungSteps,
                            theme: theme,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: AppDimensions.spaceLg),
                  OutlinedButton.icon(
                    onPressed: () {
                      HapticFeedback.selectionClick().ignore();
                      Navigator.of(context).pop();
                    },
                    icon: const Icon(Icons.arrow_back_rounded),
                    label: Text(l10n.commonBack),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _PermissionTileCard extends StatelessWidget {
  const _PermissionTileCard({
    required this.icon,
    required this.title,
    required this.description,
    required this.isGranted,
    required this.semantics,
    required this.l10n,
    required this.onEnable,
  });

  final IconData icon;
  final String title;
  final String description;
  final bool isGranted;
  final TameniSemanticColors semantics;
  final AppLocalizations l10n;
  final Future<void> Function() onEnable;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final badgeColor = isGranted ? semantics.safe : semantics.warning;
    final badgeBg =
        isGranted ? semantics.safeContainer : semantics.warningContainer;
    final badgeBorder =
        isGranted ? semantics.safeBorder : semantics.warningBorder;

    return Card(
      child: Padding(
        padding: AppDimensions.cardContentPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                Icon(
                  icon,
                  size: AppDimensions.elderButtonIconSize,
                  color: badgeColor,
                ),
                const SizedBox(width: AppDimensions.spaceMd),
                Expanded(
                  child: Text(title, style: theme.textTheme.titleLarge),
                ),
              ],
            ),
            const SizedBox(height: AppDimensions.spaceSm),
            Text(description, style: theme.textTheme.bodyMedium),
            const SizedBox(height: AppDimensions.spaceMd),
            if (isGranted)
              Container(
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: AppDimensions.spaceMd,
                  vertical: AppDimensions.spaceSm,
                ),
                decoration: BoxDecoration(
                  color: badgeBg,
                  borderRadius:
                      BorderRadius.circular(AppDimensions.statusBadgeRadius),
                  border: Border.all(color: badgeBorder),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    Icon(Icons.check_circle_rounded, color: badgeColor),
                    const SizedBox(width: AppDimensions.spaceSm),
                    Text(
                      l10n.permissionGrantedBadge,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: badgeColor,
                      ),
                    ),
                  ],
                ),
              )
            else
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: semantics.warning,
                  foregroundColor: semantics.onWarning,
                  minimumSize: const Size(
                    double.infinity,
                    AppDimensions.elderMinTouchTarget,
                  ),
                ),
                onPressed: () async {
                  HapticFeedback.heavyImpact().ignore();
                  await onEnable();
                },
                child: Text(l10n.permissionEnableButton),
              ),
          ],
        ),
      ),
    );
  }
}

class _OemStepTile extends StatelessWidget {
  const _OemStepTile({
    required this.brand,
    required this.instructions,
    required this.theme,
  });

  final String brand;
  final String instructions;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.symmetric(
        vertical: AppDimensions.spaceXs,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(brand, style: theme.textTheme.titleMedium),
          const SizedBox(height: AppDimensions.spaceXs),
          Text(instructions, style: theme.textTheme.bodyMedium),
        ],
      ),
    );
  }
}
