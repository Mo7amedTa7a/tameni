/// Pure Dart validator for Egyptian 14-digit National IDs (الرقم القومي المصري).
///
/// Extracts century, birth date, age, gender, CAPMAS governorate code,
/// and masked display format (`**********1234`).
class EgyptianNationalIdResult {
  const EgyptianNationalIdResult({
    required this.isValid,
    this.errorCode,
    this.normalized,
    this.masked,
    this.birthDate,
    this.age,
    this.gender,
    this.governorateCode,
  });

  const EgyptianNationalIdResult.invalid(String code)
      : isValid = false,
        errorCode = code,
        normalized = null,
        masked = null,
        birthDate = null,
        age = null,
        gender = null,
        governorateCode = null;

  final bool isValid;
  final String? errorCode;
  final String? normalized;
  final String? masked;
  final DateTime? birthDate;
  final int? age;
  final String? gender;
  final String? governorateCode;
}

abstract final class EgyptianNationalIdValidator {
  static const Set<String> _validGovernorateCodes = <String>{
    '01', '02', '03', '04',
    '11', '12', '13', '14', '15', '16', '17', '18', '19',
    '21', '22', '23', '24', '25', '26', '27', '28', '29',
    '31', '32', '33', '34', '35',
    '88',
  };

  /// Converts Arabic-Indic (`٠-٩`) and Extended Arabic-Indic (`۰-۹`) digits to ASCII.
  static String normalizeArabicDigits(String raw) {
    final buffer = StringBuffer();
    for (final codeUnit in raw.codeUnits) {
      if (codeUnit >= 0x0660 && codeUnit <= 0x0669) {
        buffer.writeCharCode(0x30 + (codeUnit - 0x0660));
      } else if (codeUnit >= 0x06F0 && codeUnit <= 0x06F9) {
        buffer.writeCharCode(0x30 + (codeUnit - 0x06F0));
      } else if (codeUnit == 0x20 || codeUnit == 0x2D) {
        continue;
      } else {
        buffer.writeCharCode(codeUnit);
      }
    }
    return buffer.toString().trim();
  }

  static EgyptianNationalIdResult validate(String raw, {DateTime? now}) {
    final digits = normalizeArabicDigits(raw);
    if (!RegExp(r'^[23]\d{13}$').hasMatch(digits)) {
      return const EgyptianNationalIdResult.invalid(
        'INVALID_NATIONAL_ID_FORMAT',
      );
    }

    final centuryDigit = digits[0];
    final year =
        (centuryDigit == '2' ? 1900 : 2000) + int.parse(digits.substring(1, 3));
    final month = int.parse(digits.substring(3, 5));
    final day = int.parse(digits.substring(5, 7));
    final govCode = digits.substring(7, 9);

    if (!_validGovernorateCodes.contains(govCode)) {
      return const EgyptianNationalIdResult.invalid(
        'INVALID_NATIONAL_ID_GOVERNORATE',
      );
    }

    final refNow = (now ?? DateTime.now()).toUtc();
    final birthDate = DateTime.utc(year, month, day);
    if (birthDate.year != year ||
        birthDate.month != month ||
        birthDate.day != day ||
        birthDate.isAfter(refNow)) {
      return const EgyptianNationalIdResult.invalid(
        'INVALID_NATIONAL_ID_BIRTHDATE',
      );
    }

    var age = refNow.year - year;
    if (refNow.month < month || (refNow.month == month && refNow.day < day)) {
      age -= 1;
    }

    if (age < 1 || age > 130) {
      return const EgyptianNationalIdResult.invalid('INVALID_NATIONAL_ID_AGE');
    }

    final genderDigit = int.parse(digits[12]);
    final gender = genderDigit.isOdd ? 'male' : 'female';

    return EgyptianNationalIdResult(
      isValid: true,
      normalized: digits,
      masked: '**********${digits.substring(10)}',
      birthDate: birthDate,
      age: age,
      gender: gender,
      governorateCode: govCode,
    );
  }
}
