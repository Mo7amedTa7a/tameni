import 'package:flutter/material.dart';
import 'package:tameni/core/theme/app_colors.dart';
import 'package:tameni/core/theme/app_dimensions.dart';
import 'package:tameni/core/theme/app_typography.dart';

/// Semantic theme extension exposing status surface/border tokens to widgets.
@immutable
class TameniSemanticColors extends ThemeExtension<TameniSemanticColors> {
  const TameniSemanticColors({
    required this.safe,
    required this.onSafe,
    required this.safeContainer,
    required this.safeBorder,
    required this.warning,
    required this.onWarning,
    required this.warningContainer,
    required this.warningTextDark,
    required this.warningBorder,
    required this.emergency,
    required this.onEmergency,
    required this.emergencyContainer,
    required this.emergencyTextDark,
    required this.emergencyBorder,
    required this.cardBorder,
  });

  static const TameniSemanticColors standard = TameniSemanticColors(
    safe: AppColors.primarySafe,
    onSafe: AppColors.onPrimarySafe,
    safeContainer: AppColors.safeContainer,
    safeBorder: AppColors.safeBorder,
    warning: AppColors.warningAmber,
    onWarning: AppColors.onWarningAmber,
    warningContainer: AppColors.warningContainer,
    warningTextDark: AppColors.warningTextDark,
    warningBorder: AppColors.warningBorder,
    emergency: AppColors.emergencyRed,
    onEmergency: AppColors.onEmergencyRed,
    emergencyContainer: AppColors.emergencyContainer,
    emergencyTextDark: AppColors.emergencyTextDark,
    emergencyBorder: AppColors.emergencyBorder,
    cardBorder: AppColors.cardBorder,
  );

  final Color safe;
  final Color onSafe;
  final Color safeContainer;
  final Color safeBorder;
  final Color warning;
  final Color onWarning;
  final Color warningContainer;
  final Color warningTextDark;
  final Color warningBorder;
  final Color emergency;
  final Color onEmergency;
  final Color emergencyContainer;
  final Color emergencyTextDark;
  final Color emergencyBorder;
  final Color cardBorder;

  @override
  TameniSemanticColors copyWith({
    Color? safe,
    Color? onSafe,
    Color? safeContainer,
    Color? safeBorder,
    Color? warning,
    Color? onWarning,
    Color? warningContainer,
    Color? warningTextDark,
    Color? warningBorder,
    Color? emergency,
    Color? onEmergency,
    Color? emergencyContainer,
    Color? emergencyTextDark,
    Color? emergencyBorder,
    Color? cardBorder,
  }) {
    return TameniSemanticColors(
      safe: safe ?? this.safe,
      onSafe: onSafe ?? this.onSafe,
      safeContainer: safeContainer ?? this.safeContainer,
      safeBorder: safeBorder ?? this.safeBorder,
      warning: warning ?? this.warning,
      onWarning: onWarning ?? this.onWarning,
      warningContainer: warningContainer ?? this.warningContainer,
      warningTextDark: warningTextDark ?? this.warningTextDark,
      warningBorder: warningBorder ?? this.warningBorder,
      emergency: emergency ?? this.emergency,
      onEmergency: onEmergency ?? this.onEmergency,
      emergencyContainer: emergencyContainer ?? this.emergencyContainer,
      emergencyTextDark: emergencyTextDark ?? this.emergencyTextDark,
      emergencyBorder: emergencyBorder ?? this.emergencyBorder,
      cardBorder: cardBorder ?? this.cardBorder,
    );
  }

  @override
  TameniSemanticColors lerp(
    covariant ThemeExtension<TameniSemanticColors>? other,
    double t,
  ) {
    if (other is! TameniSemanticColors) {
      return this;
    }
    return TameniSemanticColors(
      safe: Color.lerp(safe, other.safe, t) ?? safe,
      onSafe: Color.lerp(onSafe, other.onSafe, t) ?? onSafe,
      safeContainer:
          Color.lerp(safeContainer, other.safeContainer, t) ?? safeContainer,
      safeBorder: Color.lerp(safeBorder, other.safeBorder, t) ?? safeBorder,
      warning: Color.lerp(warning, other.warning, t) ?? warning,
      onWarning: Color.lerp(onWarning, other.onWarning, t) ?? onWarning,
      warningContainer:
          Color.lerp(warningContainer, other.warningContainer, t) ??
              warningContainer,
      warningTextDark:
          Color.lerp(warningTextDark, other.warningTextDark, t) ??
              warningTextDark,
      warningBorder:
          Color.lerp(warningBorder, other.warningBorder, t) ?? warningBorder,
      emergency: Color.lerp(emergency, other.emergency, t) ?? emergency,
      onEmergency:
          Color.lerp(onEmergency, other.onEmergency, t) ?? onEmergency,
      emergencyContainer:
          Color.lerp(emergencyContainer, other.emergencyContainer, t) ??
              emergencyContainer,
      emergencyTextDark:
          Color.lerp(emergencyTextDark, other.emergencyTextDark, t) ??
              emergencyTextDark,
      emergencyBorder:
          Color.lerp(emergencyBorder, other.emergencyBorder, t) ??
              emergencyBorder,
      cardBorder: Color.lerp(cardBorder, other.cardBorder, t) ?? cardBorder,
    );
  }
}

/// Application Material 3 themes for Elder Mode and Caregiver Mode.
abstract final class AppTheme {
  static const ColorScheme _colorScheme = ColorScheme(
    brightness: Brightness.light,
    primary: AppColors.primarySafe,
    onPrimary: AppColors.onPrimarySafe,
    primaryContainer: AppColors.safeContainer,
    onPrimaryContainer: AppColors.primaryText,
    secondary: AppColors.warningAmber,
    onSecondary: AppColors.onWarningAmber,
    secondaryContainer: AppColors.warningContainer,
    onSecondaryContainer: AppColors.warningTextDark,
    error: AppColors.emergencyRed,
    onError: AppColors.onEmergencyRed,
    errorContainer: AppColors.emergencyContainer,
    onErrorContainer: AppColors.emergencyTextDark,
    surface: AppColors.backgroundSurface,
    onSurface: AppColors.primaryText,
    surfaceContainerLowest: AppColors.cardSurface,
    surfaceContainerLow: AppColors.backgroundSurface,
    surfaceContainer: AppColors.cardSurface,
    onSurfaceVariant: AppColors.secondaryText,
    outline: AppColors.cardBorder,
    outlineVariant: AppColors.cardBorder,
  );

  /// Senior-friendly high-contrast theme for Elder Mode.
  static ThemeData get elderLight {
    final textTheme = AppTypography.elderTextTheme();
    return ThemeData(
      useMaterial3: true,
      colorScheme: _colorScheme,
      scaffoldBackgroundColor: AppColors.backgroundSurface,
      textTheme: textTheme,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      extensions: const <ThemeExtension<dynamic>>[
        TameniSemanticColors.standard,
      ],
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.backgroundSurface,
        foregroundColor: AppColors.primaryText,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        titleTextStyle: textTheme.headlineLarge,
      ),
      cardTheme: CardThemeData(
        color: AppColors.cardSurface,
        elevation: 0,
        margin: EdgeInsetsDirectional.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
          side: const BorderSide(
            color: AppColors.cardBorder,
            width: AppDimensions.borderSubtle,
          ),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primarySafe,
          foregroundColor: AppColors.onPrimarySafe,
          disabledBackgroundColor: AppColors.disabledSurface,
          disabledForegroundColor: AppColors.disabledText,
          minimumSize: const Size(
            AppDimensions.elderMinTouchTarget,
            AppDimensions.elderPrimaryButtonMinHeight,
          ),
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: AppDimensions.spaceLg,
            vertical: AppDimensions.spaceMd,
          ),
          textStyle: textTheme.labelLarge,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primarySafe,
          foregroundColor: AppColors.onPrimarySafe,
          minimumSize: const Size(
            AppDimensions.elderMinTouchTarget,
            AppDimensions.elderPrimaryButtonMinHeight,
          ),
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: AppDimensions.spaceLg,
            vertical: AppDimensions.spaceMd,
          ),
          textStyle: textTheme.labelLarge,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primaryText,
          minimumSize: const Size(
            AppDimensions.elderMinTouchTarget,
            AppDimensions.elderMinTouchTarget,
          ),
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: AppDimensions.spaceLg,
            vertical: AppDimensions.spaceMd,
          ),
          textStyle: textTheme.labelLarge,
          side: const BorderSide(
            color: AppColors.cardBorder,
            width: AppDimensions.borderEmphasis,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
          ),
        ),
      ),
    );
  }

  /// Structured dashboard theme for Caregiver Mode.
  static ThemeData get caregiverLight {
    final textTheme = AppTypography.caregiverTextTheme();
    return ThemeData(
      useMaterial3: true,
      colorScheme: _colorScheme,
      scaffoldBackgroundColor: AppColors.backgroundSurface,
      textTheme: textTheme,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      extensions: const <ThemeExtension<dynamic>>[
        TameniSemanticColors.standard,
      ],
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.backgroundSurface,
        foregroundColor: AppColors.primaryText,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.headlineMedium,
      ),
      cardTheme: CardThemeData(
        color: AppColors.cardSurface,
        elevation: 0,
        margin: EdgeInsetsDirectional.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
          side: const BorderSide(
            color: AppColors.cardBorder,
            width: AppDimensions.borderSubtle,
          ),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primarySafe,
          foregroundColor: AppColors.onPrimarySafe,
          minimumSize: const Size(
            AppDimensions.caregiverMinTouchTarget,
            AppDimensions.caregiverMinTouchTarget,
          ),
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: AppDimensions.spaceLg,
            vertical: AppDimensions.spaceMd,
          ),
          textStyle: textTheme.labelLarge,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primarySafe,
          foregroundColor: AppColors.onPrimarySafe,
          minimumSize: const Size(
            AppDimensions.caregiverMinTouchTarget,
            AppDimensions.caregiverMinTouchTarget,
          ),
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: AppDimensions.spaceLg,
            vertical: AppDimensions.spaceMd,
          ),
          textStyle: textTheme.labelLarge,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primaryText,
          minimumSize: const Size(
            AppDimensions.caregiverMinTouchTarget,
            AppDimensions.caregiverMinTouchTarget,
          ),
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: AppDimensions.spaceLg,
            vertical: AppDimensions.spaceMd,
          ),
          textStyle: textTheme.labelLarge,
          side: const BorderSide(
            color: AppColors.cardBorder,
            width: AppDimensions.borderSubtle,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
          ),
        ),
      ),
    );
  }
}
