import 'package:flutter/material.dart';
import 'package:tameni/core/theme/app_dimensions.dart';
import 'package:tameni/core/theme/app_theme.dart';
import 'package:tameni/l10n/app_localizations.dart';

/// Transparent Privacy Policy & Terms accurately reflecting real data handling and retention.
class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final semantics = theme.extension<TameniSemanticColors>()!;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.privacyPolicyScreenTitle)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: AppDimensions.caregiverScreenPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              _PolicyCard(
                icon: Icons.location_off_rounded,
                color: semantics.safe,
                title: l10n.privacySectionLocationTitle,
                body: l10n.privacySectionLocationBody,
                theme: theme,
              ),
              const SizedBox(height: AppDimensions.spaceMd),
              _PolicyCard(
                icon: Icons.lock_rounded,
                color: semantics.safe,
                title: l10n.privacySectionStorageTitle,
                body: l10n.privacySectionStorageBody,
                theme: theme,
              ),
              const SizedBox(height: AppDimensions.spaceMd),
              _PolicyCard(
                icon: Icons.radar_rounded,
                color: semantics.warning,
                title: l10n.privacySectionNearbyTitle,
                body: l10n.privacySectionNearbyBody,
                theme: theme,
              ),
              const SizedBox(height: AppDimensions.spaceMd),
              _PolicyCard(
                icon: Icons.delete_forever_rounded,
                color: semantics.emergency,
                title: l10n.privacySectionDeletionTitle,
                body: l10n.privacySectionDeletionBody,
                theme: theme,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PolicyCard extends StatelessWidget {
  const _PolicyCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.body,
    required this.theme,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String body;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: AppDimensions.caregiverCardPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                Icon(icon, color: color),
                const SizedBox(width: AppDimensions.spaceSm),
                Expanded(child: Text(title, style: theme.textTheme.titleLarge)),
              ],
            ),
            const SizedBox(height: AppDimensions.spaceSm),
            Text(body, style: theme.textTheme.bodyMedium),
          ],
        ),
      ),
    );
  }
}
