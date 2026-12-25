import 'package:geolocator/geolocator.dart';
import 'package:tameni/core/utils/app_logger.dart';
import 'package:tameni/features/sos/domain/entities/emergency_coordinates.dart';
import 'package:tameni/features/sos/domain/services/emergency_location_service.dart';

/// Geolocator-backed service that strictly blocks location capture outside active emergencies.
class GeolocatorEmergencyLocationService implements EmergencyLocationService {
  const GeolocatorEmergencyLocationService();

  static const String _logTag = 'EmergencyLocationService';

  @override
  Future<EmergencyCoordinates?> captureLocationForActiveEmergency({
    required bool hasExplicitConsent,
    required bool isEmergencyActive,
  }) async {
    if (!hasExplicitConsent || !isEmergencyActive) {
      return null;
    }
    return _readCurrentPositionSafely();
  }

  @override
  Future<EmergencyCoordinates?> captureOneShotUserRequestedLocation() {
    return _readCurrentPositionSafely();
  }

  Future<EmergencyCoordinates?> _readCurrentPositionSafely() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) return null;

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return null;
      }

      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 6),
        ),
      );

      return EmergencyCoordinates(
        latitude: pos.latitude,
        longitude: pos.longitude,
        capturedAt: DateTime.now().toUtc(),
      );
    } catch (error, stackTrace) {
      AppLogger.error(
        _logTag,
        'Location capture failed safely without blocking emergency flow',
        error: error,
        stackTrace: stackTrace,
      );
      return null;
    }
  }
}
