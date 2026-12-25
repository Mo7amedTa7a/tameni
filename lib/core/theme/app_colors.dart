import 'package:flutter/material.dart';

/// Centralized color tokens adhering strictly to the `senior-ux-ui` palette.
///
/// Designed for warm, high-contrast WCAG AAA readability without harsh glare.
abstract final class AppColors {
  /// Warm Off-White / Soft Ivory background surface to reduce eye strain.
  static const Color backgroundSurface = Color(0xFFFAF8F5);

  /// Subtle warm inset surface for time badges, grouped strips, and secondary pills.
  static const Color warmSurfaceAlt = Color(0xFFF3EFE8);

  /// Pure Crisp White for elevated cards and containers.
  static const Color cardSurface = Color(0xFFFFFFFF);

  /// Subtle warm border framing elevated surfaces.
  static const Color cardBorder = Color(0xFFE5E0D8);

  /// Deep Charcoal Slate primary text (7:1+ contrast on background and cards).
  static const Color primaryText = Color(0xFF1E242B);

  /// High-contrast secondary slate text for supporting metadata.
  static const Color secondaryText = Color(0xFF3E4854);

  /// Deep Teal / Emerald for primary check-in actions and safe status.
  static const Color primarySafe = Color(0xFF0F766E);
  static const Color primarySafeDark = Color(0xFF0B5C56);
  static const Color onPrimarySafe = Color(0xFFFFFFFF);
  static const Color safeContainer = Color(0xFFE6F4F2);
  static const Color safeHalo = Color(0xFFCDEBE6);
  static const Color safeBorder = Color(0xFF99D5CF);

  /// Warm Amber for pre-escalation reminder warnings.
  static const Color warningAmber = Color(0xFFD97706);
  static const Color onWarningAmber = Color(0xFFFFFFFF);
  static const Color warningContainer = Color(0xFFFEF3C7);
  static const Color warningHalo = Color(0xFFFDE68A);
  static const Color warningTextDark = Color(0xFF78350F);
  static const Color warningBorder = Color(0xFFF59E0B);

  /// High-Visibility Coral Red for urgent alarms and active emergency escalation.
  static const Color emergencyRed = Color(0xFFDC2626);
  static const Color onEmergencyRed = Color(0xFFFFFFFF);
  static const Color emergencyContainer = Color(0xFFFEE2E2);
  static const Color emergencyHalo = Color(0xFFFECACA);
  static const Color emergencyTextDark = Color(0xFF7F1D1D);
  static const Color emergencyBorder = Color(0xFFF87171);

  /// Soft tactile ambient shadows (never harsh black).
  static const Color subtleShadow = Color(0x141E242B);
  static const Color safeShadow = Color(0x330F766E);
  static const Color emergencyShadow = Color(0x26DC2626);

  /// Neutral disabled states.
  static const Color disabledSurface = Color(0xFFE8E4DC);
  static const Color disabledText = Color(0xFF6B7280);
}
