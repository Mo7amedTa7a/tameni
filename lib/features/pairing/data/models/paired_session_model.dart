import 'package:tameni/features/pairing/domain/entities/paired_session.dart';

/// JSON adapter for [PairedSession].
class PairedSessionModel {
  const PairedSessionModel({
    required this.sessionId,
    required this.caregiverId,
    required this.caregiverName,
    required this.pairedAt,
    required this.isVerified,
  });

  factory PairedSessionModel.fromDomain(PairedSession entity) {
    return PairedSessionModel(
      sessionId: entity.sessionId,
      caregiverId: entity.caregiverId,
      caregiverName: entity.caregiverName,
      pairedAt: entity.pairedAt.toUtc(),
      isVerified: entity.isVerified,
    );
  }

  factory PairedSessionModel.fromJson(Map<String, dynamic> json) {
    return PairedSessionModel(
      sessionId: json['sessionId'] as String,
      caregiverId: json['caregiverId'] as String,
      caregiverName: json['caregiverName'] as String,
      pairedAt: DateTime.parse(json['pairedAt'] as String).toUtc(),
      isVerified: json['isVerified'] as bool? ?? false,
    );
  }

  final String sessionId;
  final String caregiverId;
  final String caregiverName;
  final DateTime pairedAt;
  final bool isVerified;

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'sessionId': sessionId,
      'caregiverId': caregiverId,
      'caregiverName': caregiverName,
      'pairedAt': pairedAt.toUtc().toIso8601String(),
      'isVerified': isVerified,
    };
  }

  PairedSession toDomain() {
    return PairedSession(
      sessionId: sessionId,
      caregiverId: caregiverId,
      caregiverName: caregiverName,
      pairedAt: pairedAt,
      isVerified: isVerified,
    );
  }
}
