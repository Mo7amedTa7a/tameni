/// Platform-agnostic contract for Fingerprint / Face ID caregiver protection.
abstract interface class BiometricAuthService {
  Future<bool> isBiometricAvailable();

  Future<bool> authenticate({required String localizedReason});
}
