import 'package:tameni/features/pairing/domain/entities/paired_session.dart';
import 'package:tameni/features/pairing/domain/exceptions/pairing_exception.dart';

/// Strict Role-Based Access Control (RBAC) guard for caregiver actions.
abstract final class PairingRbacGuard {
  /// Ensures [session] represents an actively verified paired caregiver.
  ///
  /// Throws [UnauthorizedCaregiverActionException] otherwise.
  static PairedSession requireVerifiedCaregiver(PairedSession? session) {
    if (session == null || !session.isVerified || session.caregiverId.isEmpty) {
      throw const UnauthorizedCaregiverActionException();
    }
    return session;
  }
}
