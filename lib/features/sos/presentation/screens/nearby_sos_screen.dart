import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tameni/core/theme/app_dimensions.dart';
import 'package:tameni/core/theme/app_theme.dart';
import 'package:tameni/features/sos/domain/entities/nearby_sos_alert.dart';
import 'package:tameni/features/sos/presentation/providers/sos_providers.dart';
import 'package:tameni/l10n/app_localizations.dart';
import 'package:url_launcher/url_launcher.dart';

/// Displays voluntary Nearby SOS alerts with OpenStreetMap preview, Google Maps link, and abuse reporting.
class NearbySosScreen extends ConsumerWidget {
  const NearbySosScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final semantics = theme.extension<TameniSemanticColors>()!;
    final sosAsync = ref.watch(sosControllerProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.nearbySosScreenTitle),
        actions: <Widget>[
          IconButton(
            tooltip: l10n.nearbySosRefreshAction,
            onPressed: () {
              HapticFeedback.selectionClick().ignore();
              ref.read(sosControllerProvider.notifier).refreshNearbyAlerts();
            },
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: sosAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, _) => Center(
            child: Padding(
              padding: AppDimensions.caregiverScreenPadding,
              child: Text(err.toString(), style: theme.textTheme.bodyMedium),
            ),
          ),
          data: (sos) {
            return SingleChildScrollView(
              padding: AppDimensions.caregiverScreenPadding,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Card(
                    child: Padding(
                      padding: AppDimensions.caregiverCardPadding,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          Text(
                            l10n.nearbySosPrivacyTitle,
                            style: theme.textTheme.titleLarge,
                          ),
                          const SizedBox(height: AppDimensions.spaceXs),
                          Text(
                            l10n.nearbySosPrivacyDesc,
                            style: theme.textTheme.bodyMedium,
                          ),
                          SwitchListTile(
                            key: const Key('nearby_sos_broadcast_switch'),
                            contentPadding: EdgeInsetsDirectional.zero,
                            title: Text(l10n.nearbySosBroadcastSwitchLabel),
                            value: sos.broadcastToNearby,
                            onChanged: (value) {
                              ref
                                  .read(sosControllerProvider.notifier)
                                  .updateNearbyBroadcastSettings(
                                    broadcastToNearby: value,
                                    sharePhoneWithNearby:
                                        value ? sos.sharePhoneWithNearby : false,
                                  );
                            },
                          ),
                          SwitchListTile(
                            key: const Key('nearby_sos_share_phone_switch'),
                            contentPadding: EdgeInsetsDirectional.zero,
                            title: Text(l10n.nearbySosSharePhoneSwitchLabel),
                            value: sos.sharePhoneWithNearby,
                            onChanged: sos.broadcastToNearby
                                ? (value) {
                                    ref
                                        .read(sosControllerProvider.notifier)
                                        .updateNearbyBroadcastSettings(
                                          broadcastToNearby: true,
                                          sharePhoneWithNearby: value,
                                        );
                                  }
                                : null,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: AppDimensions.spaceMd),
                  ElevatedButton.icon(
                    key: const Key('nearby_sos_scan_button'),
                    onPressed: sos.isLoadingNearby
                        ? null
                        : () {
                            HapticFeedback.selectionClick().ignore();
                            ref
                                .read(sosControllerProvider.notifier)
                                .refreshNearbyAlerts();
                          },
                    icon: const Icon(Icons.radar_rounded),
                    label: Text(l10n.nearbySosScanNowButton),
                  ),
                  const SizedBox(height: AppDimensions.spaceMd),
                  if (sos.isLoadingNearby)
                    const Center(child: CircularProgressIndicator())
                  else if (sos.nearbyAlerts.isEmpty)
                    Card(
                      child: Padding(
                        padding: AppDimensions.caregiverCardPadding,
                        child: Text(
                          l10n.nearbySosNoAlerts,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium,
                        ),
                      ),
                    )
                  else
                    ...sos.nearbyAlerts.map(
                      (alert) => Padding(
                        padding: const EdgeInsetsDirectional.only(
                          bottom: AppDimensions.spaceMd,
                        ),
                        child: _NearbyAlertCard(
                          alert: alert,
                          l10n: l10n,
                          theme: theme,
                          semantics: semantics,
                          onReport: () async {
                            final ok = await ref
                                .read(sosControllerProvider.notifier)
                                .reportNearbySos(sosId: alert.sosId);
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  ok
                                      ? l10n.nearbySosReportSuccessMsg
                                      : l10n.nearbySosReportFailedMsg,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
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

class _NearbyAlertCard extends StatelessWidget {
  const _NearbyAlertCard({
    required this.alert,
    required this.l10n,
    required this.theme,
    required this.semantics,
    required this.onReport,
  });

  final NearbySosAlert alert;
  final AppLocalizations l10n;
  final ThemeData theme;
  final TameniSemanticColors semantics;
  final VoidCallback onReport;

  @override
  Widget build(BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
        side: BorderSide(
          color: semantics.emergencyBorder,
          width: AppDimensions.borderEmphasis,
        ),
      ),
      child: Padding(
        padding: AppDimensions.caregiverCardPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                Icon(Icons.sos_rounded, color: semantics.emergency),
                const SizedBox(width: AppDimensions.spaceSm),
                Expanded(
                  child: Text(
                    alert.deviceName,
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: semantics.emergencyTextDark,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppDimensions.spaceXs),
            Text(
              l10n.nearbySosDistanceMeters(alert.distanceMeters),
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: AppDimensions.spaceSm),
            ClipRRect(
              borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
              child: AspectRatio(
                aspectRatio: 16 / 9,
                child: Image.network(
                  alert.osmTileUrl,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Container(
                    color: semantics.emergencyContainer,
                    alignment: AlignmentDirectional.center,
                    child: Text(
                      '${alert.latitude.toStringAsFixed(4)}, ${alert.longitude.toStringAsFixed(4)}',
                      style: theme.textTheme.bodyMedium,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppDimensions.spaceSm),
            Text(
              l10n.nearbySosSafetyReminder,
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: AppDimensions.spaceMd),
            Wrap(
              spacing: AppDimensions.spaceSm,
              runSpacing: AppDimensions.spaceSm,
              children: <Widget>[
                ElevatedButton.icon(
                  onPressed: () async {
                    final uri = Uri.parse(alert.googleMapsUrl);
                    if (await canLaunchUrl(uri)) {
                      await launchUrl(uri, mode: LaunchMode.externalApplication);
                    }
                  },
                  icon: const Icon(Icons.map_rounded),
                  label: Text(l10n.nearbySosOpenMapsButton),
                ),
                if (alert.contactPhone != null)
                  OutlinedButton.icon(
                    onPressed: () async {
                      final uri = Uri(scheme: 'tel', path: alert.contactPhone);
                      if (await canLaunchUrl(uri)) {
                        await launchUrl(uri);
                      }
                    },
                    icon: Icon(Icons.call_rounded, color: semantics.safe),
                    label: Text(l10n.nearbySosCallRequesterButton),
                  ),
                OutlinedButton.icon(
                  onPressed: () async {
                    final uri = Uri(scheme: 'tel', path: '122');
                    if (await canLaunchUrl(uri)) {
                      await launchUrl(uri);
                    }
                  },
                  icon: Icon(Icons.local_police_rounded, color: semantics.emergency),
                  label: Text(l10n.sosCallEmergencyPoliceButton),
                ),
                TextButton.icon(
                  onPressed: onReport,
                  icon: Icon(Icons.flag_outlined, color: semantics.warning),
                  label: Text(l10n.nearbySosReportAbuseButton),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
