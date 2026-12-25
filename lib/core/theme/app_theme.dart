import 'package:flutter/material.dart';
import 'package:tameni/core/theme/app_colors.dart';
import 'package:tameni/core/theme/app_dimensions.dart';
import 'package:tameni/core/theme/app_typography.dart';

/// Semantic theme extension exposing status surface, halo, shadow, and border tokens to widgets.
@immutable
class TameniSemanticColors extends ThemeExtension<TameniSemanticColors> {
  const TameniSemanticColors({
    required this.safe,
    required this.safeDark,
    required this.onSafe,
    required this.safeContainer,
    required this.safeHalo,
    required this.safeBorder,
    required this.warning,
    required this.onWarning,
    required this.warningContainer,
    required this.warningHalo,
    required this.warningTextDark,
    required this.warningBorder,
    required this.emergency,
    required this.onEmergency,
    required this.emergencyContainer,
    required this.emergencyHalo,
    required this.emergencyTextDark,
    required this.emergencyBorder,
    required this.cardBorder,
    required this.warmInset,
    required this.subtleShadow,
    required this.safeShadow,
    required this.emergencyShadow,
  });

  static const TameniSemanticColors standard = TameniSemanticColors(
    safe: AppColors.primarySafe,
    safeDark: AppColors.primarySafeDark,
    onSafe: AppColors.onPrimarySafe,
    safeContainer: AppColors.safeContainer,
    safeHalo: AppColors.safeHalo,
    safeBorder: AppColors.safeBorder,
    warning: AppColors.warningAmber,
    onWarning: AppColors.onWarningAmber,
    warningContainer: AppColors.warningContainer,
    warningHalo: AppColors.warningHalo,
    warningTextDark: AppColors.warningTextDark,
    warningBorder: AppColors.warningBorder,
    emergency: AppColors.emergencyRed,
    onEmergency: AppColors.onEmergencyRed,
    emergencyContainer: AppColors.emergencyContainer,
    emergencyHalo: AppColors.emergencyHalo,
    emergencyTextDark: AppColors.emergencyTextDark,
    emergencyBorder: AppColors.emergencyBorder,
    cardBorder: AppColors.cardBorder,
    warmInset: AppColors.warmSurfaceAlt,
    subtleShadow: AppColors.subtleShadow,
    safeShadow: AppColors.safeShadow,
    emergencyShadow: AppColors.emergencyShadow,
  );

  final Color safe;
  final Color safeDark;
  final Color onSafe;
  final Color safeContainer;
  final Color safeHalo;
  final Color safeBorder;
  final Color warning;
  final Color onWarning;
  final Color warningContainer;
  final Color warningHalo;
  final Color warningTextDark;
  final Color warningBorder;
  final Color emergency;
  final Color onEmergency;
  final Color emergencyContainer;
  final Color emergencyHalo;
  final Color emergencyTextDark;
  final Color emergencyBorder;
  final Color cardBorder;
  final Color warmInset;
  final Color subtleShadow;
  final Color safeShadow;
  final Color emergencyShadow;

  @override
  TameniSemanticColors copyWith({
    Color? safe,
    Color? safeDark,
    Color? onSafe,
    Color? safeContainer,
    Color? safeHalo,
    Color? safeBorder,
    Color? warning,
    Color? onWarning,
    Color? warningContainer,
    Color? warningHalo,
    Color? warningTextDark,
    Color? warningBorder,
    Color? emergency,
    Color? onEmergency,
    Color? emergencyContainer,
    Color? emergencyHalo,
    Color? emergencyTextDark,
    Color? emergencyBorder,
    Color? cardBorder,
    Color? warmInset,
    Color? subtleShadow,
    Color? safeShadow,
    Color? emergencyShadow,
  }) {
    return TameniSemanticColors(
      safe: safe ?? this.safe,
      safeDark: safeDark ?? this.safeDark,
      onSafe: onSafe ?? this.onSafe,
      safeContainer: safeContainer ?? this.safeContainer,
      safeHalo: safeHalo ?? this.safeHalo,
      safeBorder: safeBorder ?? this.safeBorder,
      warning: warning ?? this.warning,
      onWarning: onWarning ?? this.onWarning,
      warningContainer: warningContainer ?? this.warningContainer,
      warningHalo: warningHalo ?? this.warningHalo,
      warningTextDark: warningTextDark ?? this.warningTextDark,
      warningBorder: warningBorder ?? this.warningBorder,
      emergency: emergency ?? this.emergency,
      onEmergency: onEmergency ?? this.onEmergency,
      emergencyContainer: emergencyContainer ?? this.emergencyContainer,
      emergencyHalo: emergencyHalo ?? this.emergencyHalo,
      emergencyTextDark: emergencyTextDark ?? this.emergencyTextDark,
      emergencyBorder: emergencyBorder ?? this.emergencyBorder,
      cardBorder: cardBorder ?? this.cardBorder,
      warmInset: warmInset ?? this.warmInset,
      subtleShadow: subtleShadow ?? this.subtleShadow,
      safeShadow: safeShadow ?? this.safeShadow,
      emergencyShadow: emergencyShadow ?? this.emergencyShadow,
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
      safeDark: Color.lerp(safeDark, other.safeDark, t) ?? safeDark,
      onSafe: Color.lerp(onSafe, other.onSafe, t) ?? onSafe,
      safeContainer:
          Color.lerp(safeContainer, other.safeContainer, t) ?? safeContainer,
      safeHalo: Color.lerp(safeHalo, other.safeHalo, t) ?? safeHalo,
      safeBorder: Color.lerp(safeBorder, other.safeBorder, t) ?? safeBorder,
      warning: Color.lerp(warning, other.warning, t) ?? warning,
      onWarning: Color.lerp(onWarning, other.onWarning, t) ?? onWarning,
      warningContainer:
          Color.lerp(warningContainer, other.warningContainer, t) ??
              warningContainer,
      warningHalo: Color.lerp(warningHalo, other.warningHalo, t) ?? warningHalo,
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
      emergencyHalo:
          Color.lerp(emergencyHalo, other.emergencyHalo, t) ?? emergencyHalo,
      emergencyTextDark:
          Color.lerp(emergencyTextDark, other.emergencyTextDark, t) ??
              emergencyTextDark,
      emergencyBorder:
          Color.lerp(emergencyBorder, other.emergencyBorder, t) ??
              emergencyBorder,
      cardBorder: Color.lerp(cardBorder, other.cardBorder, t) ?? cardBorder,
      warmInset: Color.lerp(warmInset, other.warmInset, t) ?? warmInset,
      subtleShadow:
          Color.lerp(subtleShadow, other.subtleShadow, t) ?? subtleShadow,
      safeShadow: Color.lerp(safeShadow, other.safeShadow, t) ?? safeShadow,
      emergencyShadow:
          Color.lerp(emergencyShadow, other.emergencyShadow, t) ??
              emergencyShadow,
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

  static InputDecorationTheme _buildInputTheme(double radius) {
    final borderRadius = BorderRadius.circular(radius);
    return InputDecorationTheme(
      filled: true,
      fillColor: AppColors.cardSurface,
      contentPadding: const EdgeInsetsDirectional.symmetric(
        horizontal: AppDimensions.spaceMd,
        vertical: AppDimensions.spaceMd,
      ),
      border: OutlineInputBorder(
        borderRadius: borderRadius,
        borderSide: const BorderSide(color: AppColors.cardBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: borderRadius,
        borderSide: const BorderSide(color: AppColors.cardBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: borderRadius,
        borderSide: const BorderSide(
          color: AppColors.primarySafe,
          width: AppDimensions.borderEmphasis,
        ),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: borderRadius,
        borderSide: const BorderSide(
          color: AppColors.emergencyRed,
          width: AppDimensions.borderEmphasis,
        ),
      ),
    );
  }

  static SnackBarThemeData _buildSnackBarTheme(TextStyle? bodyStyle) {
    return SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.primaryText,
      contentTextStyle: bodyStyle?.copyWith(color: AppColors.onPrimarySafe),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
      ),
    );
  }

  static DialogThemeData _buildDialogTheme(TextStyle? titleStyle) {
    return DialogThemeData(
      backgroundColor: AppColors.cardSurface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
        side: const BorderSide(color: AppColors.cardBorder),
      ),
      titleTextStyle: titleStyle,
    );
  }

  static ChipThemeData _buildChipTheme(TextStyle? labelStyle) {
    return ChipThemeData(
      backgroundColor: AppColors.warmSurfaceAlt,
      selectedColor: AppColors.safeContainer,
      side: const BorderSide(color: AppColors.cardBorder),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
      ),
      labelStyle: labelStyle,
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AppDimensions.spaceSm,
        vertical: AppDimensions.spaceXs,
      ),
    );
  }

  static SegmentedButtonThemeData _buildSegmentedTheme(TextStyle? labelStyle) {
    return SegmentedButtonThemeData(
      style: ButtonStyle(
        textStyle: WidgetStatePropertyAll<TextStyle?>(labelStyle),
        shape: WidgetStatePropertyAll<OutlinedBorder>(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
          ),
        ),
        side: const WidgetStatePropertyAll<BorderSide>(
          BorderSide(color: AppColors.cardBorder),
        ),
        backgroundColor: WidgetStateProperty.resolveWith<Color?>((states) {
          if (states.contains(WidgetState.selected)) {
            return AppColors.primarySafe;
          }
          return AppColors.cardSurface;
        }),
        foregroundColor: WidgetStateProperty.resolveWith<Color?>((states) {
          if (states.contains(WidgetState.selected)) {
            return AppColors.onPrimarySafe;
          }
          return AppColors.primaryText;
        }),
      ),
    );
  }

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
      dividerTheme: const DividerThemeData(
        color: AppColors.cardBorder,
        thickness: AppDimensions.borderSubtle,
      ),
      inputDecorationTheme: _buildInputTheme(AppDimensions.radiusMd),
      snackBarTheme: _buildSnackBarTheme(textTheme.bodyMedium),
      dialogTheme: _buildDialogTheme(textTheme.titleLarge),
      chipTheme: _buildChipTheme(textTheme.bodySmall),
      segmentedButtonTheme: _buildSegmentedTheme(textTheme.labelMedium),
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
        surfaceTintColor: Colors.transparent,
        elevation: 1,
        shadowColor: AppColors.subtleShadow,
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
          elevation: 2,
          shadowColor: AppColors.safeShadow,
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
          backgroundColor: AppColors.cardSurface,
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
      dividerTheme: const DividerThemeData(
        color: AppColors.cardBorder,
        thickness: AppDimensions.borderSubtle,
      ),
      inputDecorationTheme: _buildInputTheme(AppDimensions.radiusSm),
      snackBarTheme: _buildSnackBarTheme(textTheme.bodyMedium),
      dialogTheme: _buildDialogTheme(textTheme.titleLarge),
      chipTheme: _buildChipTheme(textTheme.bodySmall),
      segmentedButtonTheme: _buildSegmentedTheme(textTheme.labelMedium),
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
        surfaceTintColor: Colors.transparent,
        elevation: 1,
        shadowColor: AppColors.subtleShadow,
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
          elevation: 1,
          shadowColor: AppColors.safeShadow,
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
          backgroundColor: AppColors.cardSurface,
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
