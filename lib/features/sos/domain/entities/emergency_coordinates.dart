/// Emergency coordinates captured strictly during active escalation or confirmed SOS.
class EmergencyCoordinates {
  const EmergencyCoordinates({
    required this.latitude,
    required this.longitude,
    required this.capturedAt,
  });

  final double latitude;
  final double longitude;
  final DateTime capturedAt;
}
