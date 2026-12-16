const E164_REGEX = /^\+[1-9]\d{6,14}$/;
const SEPARATORS_REGEX = /[\s\-()]/g;

/**
 * Strips whitespace, dashes, and parentheses, converting leading `00` to `+`.
 * Returns null if the normalized number is not valid E.164.
 */
function sanitizeToE164(rawPhone) {
  if (typeof rawPhone !== 'string') {
    return null;
  }
  let normalized = rawPhone.trim().replace(SEPARATORS_REGEX, '');
  if (normalized.startsWith('00')) {
    normalized = `+${normalized.substring(2)}`;
  }
  return E164_REGEX.test(normalized) ? normalized : null;
}

/**
 * Masks sensitive digits for UI and audit logs (e.g. `+20******5678`).
 */
function maskPhone(phone) {
  if (typeof phone !== 'string') {
    return '****';
  }
  const trimmed = phone.trim();
  if (trimmed.length <= 6) {
    return '****';
  }
  const prefixEnd = trimmed.startsWith('+') ? 3 : 2;
  const suffixStart = trimmed.length - 4;
  if (suffixStart <= prefixEnd) {
    return `****${trimmed.substring(suffixStart)}`;
  }
  return `${trimmed.substring(0, prefixEnd)}${'*'.repeat(
    suffixStart - prefixEnd
  )}${trimmed.substring(suffixStart)}`;
}

const TELEGRAM_USERNAME_REGEX = /^@[A-Za-z0-9_]{3,32}$/;

/**
 * Normalizes an optional Telegram username (`username` -> `@username`).
 * Returns null if blank, or `'INVALID'` if non-blank and malformed.
 */
function sanitizeTelegramUsername(raw) {
  if (raw == null || typeof raw !== 'string') {
    return null;
  }
  const trimmed = raw.trim();
  if (!trimmed) {
    return null;
  }
  const normalized = trimmed.startsWith('@') ? trimmed : `@${trimmed}`;
  return TELEGRAM_USERNAME_REGEX.test(normalized) ? normalized : 'INVALID';
}

module.exports = {
  sanitizeToE164,
  maskPhone,
  sanitizeTelegramUsername,
};
