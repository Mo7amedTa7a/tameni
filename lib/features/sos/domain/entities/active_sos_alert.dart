/// Active SOS emergency session (1-hour duration unless resolved earlier by the elder).
class ActiveSosAlert {
  const ActiveSosAlert({
    required this.sosId,
    required this.startedAt,
    required this.expiresAt,
    required this.source,
    required this.broadcastToNearby,
    required this.sharePhoneWithNearby,
    this.statusUrl,
    this.latitude,
    this.longitude,
  });

  factory ActiveSosAlert.fromJson(Map<String, dynamic> json) {
    return ActiveSosAlert(
      sosId: json['sosId'] as String,
      startedAt: DateTime.parse(json['startedAt'] as String).toUtc(),
      expiresAt: DateTime.parse(json['expiresAt'] as String).toUtc(),
      source: json['source'] as String? ?? 'app',
      broadcastToNearby: json['broadcastToNearby'] == true,
      sharePhoneWithNearby: json['sharePhoneWithNearby'] == true,
      statusUrl: json['statusUrl'] as String?,
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
    );
  }

  final String sosId;
  final DateTime startedAt;
  final DateTime expiresAt;
  final String source;
  final bool broadcastToNearby;
  final bool sharePhoneWithNearby;
  final String? statusUrl;
  final double? latitude;
  final double? longitude;

  bool isExpired(DateTime now) => !now.toUtc().isBefore(expiresAt.toUtc());

  int remainingMinutes(DateTime now) {
    final diff = expiresAt.toUtc().difference(now.toUtc());
    if (diff.isNegative) return 0;
    return diff.inMinutes + (diff.inSeconds % 60 > 0 ? 1 : 0);
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'sosId': sosId,
      'startedAt': startedAt.toUtc().toIso8601String(),
      'expiresAt': expiresAt.toUtc().toIso8601String(),
      'source': source,
      'broadcastToNearby': broadcastToNearby,
      'sharePhoneWithNearby': sharePhoneWithNearby,
      'statusUrl': ?statusUrl,
      'latitude': ?latitude,
      'longitude': ?longitude,
    };
  }
}
