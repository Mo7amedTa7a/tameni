/// Utilities for validating, normalizing, and masking emergency phone numbers.
abstract final class PhoneSanitizer {
  static final RegExp _e164Regex = RegExp(r'^\+[1-9]\d{6,14}$');
  static final RegExp _separatorsRegex = RegExp(r'[\s\-\(\)]');
  static final RegExp _telegramRegex = RegExp(r'^@[A-Za-z0-9_]{3,32}$');

  /// Normalizes an optional Telegram username (`username` -> `@username`).
  ///
  /// Returns `null` if blank; throws [FormatException] if non-blank and invalid.
  static String? sanitizeTelegramUsername(String? rawUsername) {
    if (rawUsername == null) return null;
    final trimmed = rawUsername.trim();
    if (trimmed.isEmpty) return null;
    final normalized = trimmed.startsWith('@') ? trimmed : '@$trimmed';
    if (!_telegramRegex.hasMatch(normalized)) {
      throw const FormatException('INVALID_TELEGRAM_USERNAME');
    }
    return normalized;
  }

  /// Returns `true` if [phone] strictly conforms to E.164 format (e.g. `+201012345678`).
  static bool isValidE164(String phone) => _e164Regex.hasMatch(phone.trim());

  /// Strips spaces, dashes, and parentheses, converting leading `00` to `+`.
  ///
  /// Returns `null` if the resulting number is not a valid E.164 phone number.
  static String? sanitizeToE164(String rawPhone) {
    var normalized = rawPhone.trim().replaceAll(_separatorsRegex, '');
    if (normalized.startsWith('00')) {
      normalized = '+${normalized.substring(2)}';
    }
    return isValidE164(normalized) ? normalized : null;
  }

  /// Masks sensitive digits for UI logs while preserving prefix and last 4 digits.
  static String maskForDisplay(String phone) {
    final trimmed = phone.trim();
    if (trimmed.length <= 6) {
      return '****';
    }
    final prefixEnd = trimmed.startsWith('+') ? 3 : 2;
    final suffixStart = trimmed.length - 4;
    if (suffixStart <= prefixEnd) {
      return '****${trimmed.substring(suffixStart)}';
    }
    final maskLength = suffixStart - prefixEnd;
    return '${trimmed.substring(0, prefixEnd)}'
        '${'*' * maskLength}'
        '${trimmed.substring(suffixStart)}';
  }
}
