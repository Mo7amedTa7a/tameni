import 'package:flutter/material.dart';

/// Centralized spacing, radii, border widths, and senior-safe touch targets.
abstract final class AppDimensions {
  // Elder Mode Touch Targets & Action Dimensions
  static const double elderMinTouchTarget = 64.0;
  static const double elderPrimaryButtonMinHeight = 96.0;
  static const double elderPrimaryButtonPreferredHeight = 108.0;
  static const double elderPrimaryButtonMaxHeight = 120.0;
  static const double minInteractiveSpacing = 16.0;

  // Caregiver Mode Touch Target
  static const double caregiverMinTouchTarget = 48.0;

  // Spacing Scale
  static const double spaceXs = 4.0;
  static const double spaceSm = 8.0;
  static const double spaceMd = 16.0;
  static const double spaceLg = 24.0;
  static const double spaceXl = 32.0;
  static const double space2Xl = 48.0;

  // Screen & Card Paddings (Directional-ready)
  static const EdgeInsetsDirectional elderScreenPadding =
      EdgeInsetsDirectional.symmetric(horizontal: spaceLg, vertical: spaceLg);
  static const EdgeInsetsDirectional caregiverScreenPadding =
      EdgeInsetsDirectional.symmetric(horizontal: spaceMd, vertical: spaceMd);
  static const EdgeInsetsDirectional cardContentPadding =
      EdgeInsetsDirectional.all(spaceLg);
  static const EdgeInsetsDirectional caregiverCardPadding =
      EdgeInsetsDirectional.all(spaceMd);

  // Corner Radii
  static const double radiusSm = 12.0;
  static const double radiusMd = 16.0;
  static const double radiusLg = 20.0;
  static const double radiusXl = 24.0;
  static const double statusBadgeRadius = 12.0;

  // Border Widths
  static const double borderSubtle = 1.0;
  static const double borderEmphasis = 2.0;
  static const double borderFocus = 3.0;

  // Icon & QR Dimensions
  static const double elderStatusIconSize = 48.0;
  static const double elderWakeHeroIconSize = 64.0;
  static const double elderButtonIconSize = 32.0;
  static const double caregiverIconSize = 24.0;
  static const double qrCodeSize = 220.0;
  static const int qrQuietZoneModules = 2;
}
