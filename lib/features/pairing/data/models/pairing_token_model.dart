import 'package:tameni/features/pairing/domain/entities/pairing_token.dart';

/// JSON adapter for [PairingToken].
class PairingTokenModel {
  const PairingTokenModel({
    required this.otpCode,
    required this.qrPayload,
    required this.createdAt,
    required this.expiresAt,
    required this.isUsed,
  });

  factory PairingTokenModel.fromDomain(PairingToken entity) {
    return PairingTokenModel(
      otpCode: entity.otpCode,
      qrPayload: entity.qrPayload,
      createdAt: entity.createdAt.toUtc(),
      expiresAt: entity.expiresAt.toUtc(),
      isUsed: entity.isUsed,
    );
  }

  factory PairingTokenModel.fromJson(Map<String, dynamic> json) {
    return PairingTokenModel(
      otpCode: json['otpCode'] as String,
      qrPayload: json['qrPayload'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String).toUtc(),
      expiresAt: DateTime.parse(json['expiresAt'] as String).toUtc(),
      isUsed: json['isUsed'] as bool? ?? false,
    );
  }

  final String otpCode;
  final String qrPayload;
  final DateTime createdAt;
  final DateTime expiresAt;
  final bool isUsed;

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'otpCode': otpCode,
      'qrPayload': qrPayload,
      'createdAt': createdAt.toUtc().toIso8601String(),
      'expiresAt': expiresAt.toUtc().toIso8601String(),
      'isUsed': isUsed,
    };
  }

  PairingToken toDomain() {
    return PairingToken(
      otpCode: otpCode,
      qrPayload: qrPayload,
      createdAt: createdAt,
      expiresAt: expiresAt,
      isUsed: isUsed,
    );
  }
}
