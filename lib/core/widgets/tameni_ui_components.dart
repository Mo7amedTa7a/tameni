import 'package:flutter/material.dart';
import 'package:tameni/core/theme/app_dimensions.dart';
import 'package:tameni/core/theme/app_theme.dart';

/// Soft concentric circular icon medallion used across Elder & Caregiver screens.
class TameniIconMedallion extends StatelessWidget {
  const TameniIconMedallion({
    super.key,
    required this.icon,
    required this.iconColor,
    required this.backgroundColor,
    this.haloColor,
    this.iconSize = AppDimensions.elderStatusIconSize,
    this.innerPadding = AppDimensions.spaceMd,
    this.haloPadding = AppDimensions.spaceSm,
  });

  final IconData icon;
  final Color iconColor;
  final Color backgroundColor;
  final Color? haloColor;
  final double iconSize;
  final double innerPadding;
  final double haloPadding;

  @override
  Widget build(BuildContext context) {
    final inner = Container(
      padding: EdgeInsetsDirectional.all(innerPadding),
      decoration: BoxDecoration(
        color: backgroundColor,
        shape: BoxShape.circle,
      ),
      child: Icon(icon, size: iconSize, color: iconColor),
    );

    if (haloColor == null) return inner;

    return Container(
      padding: EdgeInsetsDirectional.all(haloPadding),
      decoration: BoxDecoration(
        color: haloColor,
        shape: BoxShape.circle,
      ),
      child: inner,
    );
  }
}

/// High-contrast semantic status pill pairing an icon and explicit label (never color alone).
class TameniStatusPill extends StatelessWidget {
  const TameniStatusPill({
    super.key,
    required this.icon,
    required this.label,
    required this.foregroundColor,
    required this.backgroundColor,
    required this.borderColor,
    this.textStyle,
  });

  final IconData icon;
  final String label;
  final Color foregroundColor;
  final Color backgroundColor;
  final Color borderColor;
  final TextStyle? textStyle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AppDimensions.spaceMd,
        vertical: AppDimensions.spaceSm,
      ),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(AppDimensions.radiusXl),
        border: Border.all(
          color: borderColor,
          width: AppDimensions.borderSubtle,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(
            icon,
            size: AppDimensions.caregiverIconSize,
            color: foregroundColor,
          ),
          const SizedBox(width: AppDimensions.spaceSm),
          Flexible(
            child: Text(
              label,
              style: (textStyle ?? theme.textTheme.labelMedium)?.copyWith(
                color: foregroundColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Structured section title header with tinted icon badge and optional trailing action.
class TameniSectionHeader extends StatelessWidget {
  const TameniSectionHeader({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.accentColor,
    this.badgeBackground,
    this.trailing,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final Color? accentColor;
  final Color? badgeBackground;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantics = theme.extension<TameniSemanticColors>()!;
    final color = accentColor ?? semantics.safe;
    final bg = badgeBackground ?? semantics.safeContainer;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: <Widget>[
        Container(
          padding: const EdgeInsetsDirectional.all(AppDimensions.spaceSm),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
          ),
          child: Icon(
            icon,
            size: AppDimensions.caregiverIconSize,
            color: color,
          ),
        ),
        const SizedBox(width: AppDimensions.spaceSm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(title, style: theme.textTheme.titleLarge),
              if (subtitle != null && subtitle!.isNotEmpty) ...<Widget>[
                const SizedBox(height: AppDimensions.spaceXs),
                Text(subtitle!, style: theme.textTheme.bodySmall),
              ],
            ],
          ),
        ),
        if (trailing != null) ...<Widget>[
          const SizedBox(width: AppDimensions.spaceSm),
          trailing!,
        ],
      ],
    );
  }
}

/// Compact Caregiver metric box (battery, network, push status, check-in state).
class TameniMetricTile extends StatelessWidget {
  const TameniMetricTile({
    super.key,
    required this.icon,
    required this.label,
    required this.accentColor,
    required this.backgroundColor,
    this.borderColor,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final Color accentColor;
  final Color backgroundColor;
  final Color? borderColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantics = theme.extension<TameniSemanticColors>()!;

    final child = Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AppDimensions.spaceMd,
        vertical: AppDimensions.spaceSm,
      ),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
        border: Border.all(
          color: borderColor ?? semantics.cardBorder,
          width: AppDimensions.borderSubtle,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: AppDimensions.caregiverIconSize, color: accentColor),
          const SizedBox(width: AppDimensions.spaceSm),
          Flexible(
            child: Text(
              label,
              style: theme.textTheme.labelMedium?.copyWith(
                color: theme.colorScheme.onSurface,
              ),
            ),
          ),
        ],
      ),
    );

    if (onTap == null) return child;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
      child: child,
    );
  }
}

/// Clean tactile service card for Caregiver Services Hub grid.
class TameniHubActionCard extends StatelessWidget {
  const TameniHubActionCard({
    super.key,
    required this.icon,
    required this.label,
    required this.accentColor,
    required this.badgeColor,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color accentColor;
  final Color badgeColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantics = theme.extension<TameniSemanticColors>()!;

    return Material(
      color: theme.colorScheme.surfaceContainerLowest,
      borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
        child: Container(
          padding: const EdgeInsetsDirectional.all(AppDimensions.spaceMd),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
            border: Border.all(color: semantics.cardBorder),
          ),
          child: Row(
            children: <Widget>[
              Container(
                padding: const EdgeInsetsDirectional.all(AppDimensions.spaceSm),
                decoration: BoxDecoration(
                  color: badgeColor,
                  borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
                ),
                child: Icon(
                  icon,
                  size: AppDimensions.caregiverIconSize,
                  color: accentColor,
                ),
              ),
              const SizedBox(width: AppDimensions.spaceSm),
              Expanded(
                child: Text(
                  label,
                  style: theme.textTheme.labelLarge,
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
