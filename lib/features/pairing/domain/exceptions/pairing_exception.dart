/// Base exception for pairing and caregiver RBAC failures.
sealed class PairingException implements Exception {
  const PairingException(this.message);
  final String message;

  @override
  String toString() => '$runtimeType: $message';
}

class PairingCodeInvalidException extends PairingException {
  const PairingCodeInvalidException([super.message = 'Invalid pairing code']);
}

class PairingCodeExpiredException extends PairingException {
  const PairingCodeExpiredException([super.message = 'Pairing code expired']);
}

class PairingCodeAlreadyUsedException extends PairingException {
  const PairingCodeAlreadyUsedException([
    super.message = 'Pairing code already used',
  ]);
}

class UnauthorizedCaregiverActionException extends PairingException {
  const UnauthorizedCaregiverActionException([
    super.message = 'Caregiver must be verified and paired for this action',
  ]);
}

class PairingNetworkException extends PairingException {
  const PairingNetworkException([
    super.message = 'Network error while verifying pairing code with server',
  ]);
}
