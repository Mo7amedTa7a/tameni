const crypto = require('crypto');

const EGYPT_GOVERNORATE_CODES = new Set([
  '01', '02', '03', '04',
  '11', '12', '13', '14', '15', '16', '17', '18', '19',
  '21', '22', '23', '24', '25', '26', '27', '28', '29',
  '31', '32', '33', '34', '35',
  '88',
]);

function normalizeArabicDigits(raw) {
  if (typeof raw !== 'string') return '';
  return raw
    .replace(/[\u0660-\u0669]/g, (d) => String(d.charCodeAt(0) - 0x0660))
    .replace(/[\u06F0-\u06F9]/g, (d) => String(d.charCodeAt(0) - 0x06f0))
    .replace(/[\s-]/g, '')
    .trim();
}

function hashNationalId(normalized14Digits) {
  return crypto
    .createHash('sha256')
    .update(`tameni_eg_nid_v1:${normalized14Digits}`)
    .digest('hex');
}

function maskNationalId(normalized14Digits) {
  return `**********${normalized14Digits.slice(-4)}`;
}

/**
 * Validates a 14-digit Egyptian National ID (الرقم القومي المصري)
 * and derives birthDate, age, gender, governorateCode, SHA-256 hash, and masked string.
 */
function validateEgyptianNationalId(raw, now = new Date()) {
  const digits = normalizeArabicDigits(raw);
  if (!/^[23]\d{13}$/.test(digits)) {
    return { valid: false, error: 'INVALID_NATIONAL_ID_FORMAT' };
  }

  const centuryDigit = digits[0];
  const year = (centuryDigit === '2' ? 1900 : 2000) + Number(digits.slice(1, 3));
  const month = Number(digits.slice(3, 5));
  const day = Number(digits.slice(5, 7));
  const govCode = digits.slice(7, 9);

  if (!EGYPT_GOVERNORATE_CODES.has(govCode)) {
    return { valid: false, error: 'INVALID_NATIONAL_ID_GOVERNORATE' };
  }

  const birthDate = new Date(Date.UTC(year, month - 1, day));
  if (
    birthDate.getUTCFullYear() !== year ||
    birthDate.getUTCMonth() !== month - 1 ||
    birthDate.getUTCDate() !== day ||
    birthDate.getTime() > now.getTime()
  ) {
    return { valid: false, error: 'INVALID_NATIONAL_ID_BIRTHDATE' };
  }

  let age = now.getUTCFullYear() - year;
  const monthDiff = now.getUTCMonth() - (month - 1);
  if (monthDiff < 0 || (monthDiff === 0 && now.getUTCDate() < day)) {
    age--;
  }

  if (age < 1 || age > 130) {
    return { valid: false, error: 'INVALID_NATIONAL_ID_AGE' };
  }

  const genderDigit = Number(digits[12]);
  const gender = genderDigit % 2 === 1 ? 'male' : 'female';

  return {
    valid: true,
    normalized: digits,
    hash: hashNationalId(digits),
    masked: maskNationalId(digits),
    birthDate: birthDate.toISOString().slice(0, 10),
    age,
    gender,
    governorateCode: govCode,
  };
}

function hashSecretPin(rawPin) {
  const pin = normalizeArabicDigits(String(rawPin || ''));
  const salt = crypto.randomBytes(16).toString('hex');
  const derived = crypto.scryptSync(pin, salt, 32).toString('hex');
  return `${salt}:${derived}`;
}

function verifySecretPin(rawPin, storedHash) {
  if (typeof storedHash !== 'string' || !storedHash.includes(':')) {
    return false;
  }
  const pin = normalizeArabicDigits(String(rawPin || ''));
  const [salt, expectedHex] = storedHash.split(':');
  if (!salt || !expectedHex) return false;
  const actualBuf = crypto.scryptSync(pin, salt, 32);
  const expectedBuf = Buffer.from(expectedHex, 'hex');
  if (actualBuf.length !== expectedBuf.length) return false;
  return crypto.timingSafeEqual(actualBuf, expectedBuf);
}

module.exports = {
  hashNationalId,
  hashSecretPin,
  maskNationalId,
  normalizeArabicDigits,
  validateEgyptianNationalId,
  verifySecretPin,
};
