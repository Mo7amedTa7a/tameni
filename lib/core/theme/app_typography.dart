import 'package:flutter/material.dart';
import 'package:tameni/core/theme/app_colors.dart';

/// Centralized typography scales using bundled offline `Cairo` font for Arabic RTL & Latin clarity.
abstract final class AppTypography {
  static const String fontFamilyName = 'Cairo';

  static TextStyle _cairo(
    double size,
    FontWeight weight, {
    Color color = AppColors.primaryText,
    double height = 1.5,
  }) {
    return TextStyle(
      fontFamily: fontFamilyName,
      fontSize: size,
      fontWeight: weight,
      fontVariations: <FontVariation>[
        FontVariation('wght', weight.value.toDouble()),
      ],
      color: color,
      height: height,
    );
  }

  /// High-legibility Elder Mode typography.
  ///
  /// Enforces minimum `20sp` across all body/label styles, `28sp–36sp` for
  /// primary status headers, and `24sp` bold for primary action button labels.
  static TextTheme elderTextTheme() {
    return TextTheme(
      displayLarge: _cairo(36.0, FontWeight.w700, height: 1.35),
      displayMedium: _cairo(32.0, FontWeight.w700, height: 1.35),
      displaySmall: _cairo(28.0, FontWeight.w700, height: 1.4),
      headlineLarge: _cairo(28.0, FontWeight.w700, height: 1.4),
      headlineMedium: _cairo(26.0, FontWeight.w700, height: 1.4),
      headlineSmall: _cairo(24.0, FontWeight.w700, height: 1.45),
      titleLarge: _cairo(24.0, FontWeight.w700, height: 1.45),
      titleMedium: _cairo(22.0, FontWeight.w600, height: 1.45),
      titleSmall: _cairo(20.0, FontWeight.w600, height: 1.45),
      bodyLarge: _cairo(22.0, FontWeight.w500),
      bodyMedium: _cairo(20.0, FontWeight.w400),
      bodySmall: _cairo(20.0, FontWeight.w400, color: AppColors.secondaryText),
      labelLarge: _cairo(24.0, FontWeight.w700, height: 1.3),
      labelMedium: _cairo(20.0, FontWeight.w600, height: 1.4),
      labelSmall: _cairo(20.0, FontWeight.w500, color: AppColors.secondaryText),
    );
  }

  /// Structured, readable dashboard typography for Caregiver Mode.
  static TextTheme caregiverTextTheme() {
    return TextTheme(
      displayLarge: _cairo(32.0, FontWeight.w700, height: 1.35),
      displayMedium: _cairo(28.0, FontWeight.w700, height: 1.35),
      headlineLarge: _cairo(26.0, FontWeight.w700, height: 1.35),
      headlineMedium: _cairo(22.0, FontWeight.w700),
      headlineSmall: _cairo(20.0, FontWeight.w700),
      titleLarge: _cairo(20.0, FontWeight.w700),
      titleMedium: _cairo(18.0, FontWeight.w600),
      titleSmall: _cairo(16.0, FontWeight.w600),
      bodyLarge: _cairo(16.0, FontWeight.w500),
      bodyMedium: _cairo(15.0, FontWeight.w400),
      bodySmall: _cairo(14.0, FontWeight.w400, color: AppColors.secondaryText),
      labelLarge: _cairo(16.0, FontWeight.w700, height: 1.3),
      labelMedium: _cairo(14.0, FontWeight.w600),
      labelSmall: _cairo(13.0, FontWeight.w500, color: AppColors.secondaryText),
    );
  }
}
