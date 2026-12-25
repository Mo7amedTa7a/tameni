import 'package:tameni/features/caregiver_dashboard/domain/entities/emergency_contact.dart';

/// JSON adapter for [EmergencyContact].
class EmergencyContactModel {
  const EmergencyContactModel({
    required this.id,
    required this.name,
    required this.relationship,
    required this.e164Phone,
    this.telegramUsername,
    this.personalMessage,
    required this.updatedAt,
    required this.updatedByActorId,
  });

  factory EmergencyContactModel.fromDomain(EmergencyContact entity) {
    return EmergencyContactModel(
      id: entity.id,
      name: entity.name,
      relationship: entity.relationship,
      e164Phone: entity.e164Phone,
      telegramUsername: entity.telegramUsername,
      personalMessage: entity.personalMessage,
      updatedAt: entity.updatedAt.toUtc(),
      updatedByActorId: entity.updatedByActorId,
    );
  }

  factory EmergencyContactModel.fromJson(Map<String, dynamic> json) {
    return EmergencyContactModel(
      id: json['id'] as String,
      name: json['name'] as String,
      relationship: json['relationship'] as String,
      e164Phone: json['e164Phone'] as String,
      telegramUsername: json['telegramUsername'] as String?,
      personalMessage: json['personalMessage'] as String?,
      updatedAt: DateTime.parse(json['updatedAt'] as String).toUtc(),
      updatedByActorId: json['updatedByActorId'] as String,
    );
  }

  final String id;
  final String name;
  final String relationship;
  final String e164Phone;
  final String? telegramUsername;
  final String? personalMessage;
  final DateTime updatedAt;
  final String updatedByActorId;

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'name': name,
      'relationship': relationship,
      'e164Phone': e164Phone,
      'telegramUsername': ?telegramUsername,
      'personalMessage': ?personalMessage,
      'updatedAt': updatedAt.toUtc().toIso8601String(),
      'updatedByActorId': updatedByActorId,
    };
  }

  EmergencyContact toDomain() {
    return EmergencyContact(
      id: id,
      name: name,
      relationship: relationship,
      e164Phone: e164Phone,
      telegramUsername: telegramUsername,
      personalMessage: personalMessage,
      updatedAt: updatedAt,
      updatedByActorId: updatedByActorId,
    );
  }
}
