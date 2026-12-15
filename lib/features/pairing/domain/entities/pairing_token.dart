/// Short-lived, single-use cryptographic OTP/QR pairing token.
class PairingToken {
  const PairingToken({
    required this.otpCode,
    required this.qrPayload,
    required this.createdAt,
    required this.expiresAt,
    this.isUsed = false,
  });

  final String otpCode;
  final String qrPayload;
  final DateTime createdAt;
  final DateTime expiresAt;
  final bool isUsed;

  bool isExpiredAt(DateTime now) => !now.toUtc().isBefore(expiresAt.toUtc());

  bool isValidAt(DateTime now) => !isUsed && !isExpiredAt(now);

  PairingToken markUsed() {
    return PairingToken(
      otpCode: otpCode,
      qrPayload: qrPayload,
      createdAt: createdAt,
      expiresAt: expiresAt,
      isUsed: true,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is PairingToken &&
        other.otpCode == otpCode &&
        other.qrPayload == qrPayload &&
        other.createdAt == createdAt &&
        other.expiresAt == expiresAt &&
        other.isUsed == isUsed;
  }

  @override
  int get hashCode =>
      Object.hash(otpCode, qrPayload, createdAt, expiresAt, isUsed);
}
