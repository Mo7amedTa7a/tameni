import 'package:tameni/features/sos/domain/entities/emergency_coordinates.dart';

/// Privacy-enforced location service capturing coordinates ONLY during active emergencies.
abstract interface class EmergencyLocationService {
  /// Returns coordinates ONLY when [hasExplicitConsent] AND [isEmergencyActive] are both true.
  Future<EmergencyCoordinates?> captureLocationForActiveEmergency({
    required bool hasExplicitConsent,
    required bool isEmergencyActive,
  });

  /// One-shot user-initiated coordinate read for checking nearby SOS alerts.
  Future<EmergencyCoordinates?> captureOneShotUserRequestedLocation();
}
