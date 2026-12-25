import 'dart:math' as math;

/// Nearby active SOS alert shared voluntarily by a user in distress.
class NearbySosAlert {
  const NearbySosAlert({
    required this.sosId,
    required this.deviceName,
    required this.latitude,
    required this.longitude,
    required this.distanceMeters,
    required this.createdAt,
    this.contactPhone,
    this.reportCount = 0,
  });

  factory NearbySosAlert.fromJson(Map<String, dynamic> json) {
    return NearbySosAlert(
      sosId: json['sosId'] as String,
      deviceName: json['deviceName'] as String? ?? 'Tameni User',
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      distanceMeters: (json['distanceMeters'] as num?)?.toInt() ?? 0,
      createdAt: DateTime.parse(json['createdAt'] as String).toUtc(),
      contactPhone: json['contactPhone'] as String?,
      reportCount: (json['reportCount'] as num?)?.toInt() ?? 0,
    );
  }

  final String sosId;
  final String deviceName;
  final double latitude;
  final double longitude;
  final int distanceMeters;
  final DateTime createdAt;
  final String? contactPhone;
  final int reportCount;

  String get googleMapsUrl =>
      'https://www.google.com/maps/search/?api=1&query=$latitude,$longitude';

  /// OpenStreetMap standard Slippy Map tile URL at zoom 15 for lightweight static preview.
  String get osmTileUrl {
    const zoom = 15;
    final n = math.pow(2, zoom).toDouble();
    final x = ((longitude + 180.0) / 360.0 * n).floor();
    final latRad = latitude * math.pi / 180.0;
    final y = ((1.0 - math.log(math.tan(latRad) + 1.0 / math.cos(latRad)) / math.pi) /
            2.0 *
            n)
        .floor();
    return 'https://tile.openstreetmap.org/$zoom/$x/$y.png';
  }
}
