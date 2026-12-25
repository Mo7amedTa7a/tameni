import 'package:tameni/core/utils/phone_sanitizer.dart';

/// Validated E.164 emergency contact linked to the elder's safety plan.
class EmergencyContact {
  const EmergencyContact({
    required this.id,
    required this.name,
    required this.relationship,
    required this.e164Phone,
    this.telegramUsername,
    this.personalMessage,
    required this.updatedAt,
    required this.updatedByActorId,
  });

  final String id;
  final String name;
  final String relationship;
  final String e164Phone;
  final String? telegramUsername;
  final String? personalMessage;
  final DateTime updatedAt;
  final String updatedByActorId;

  /// Masked display format for UI logs (e.g. `+20******5678`).
  String get maskedPhone => PhoneSanitizer.maskForDisplay(e164Phone);

  bool get hasPersonalMessage =>
      personalMessage != null && personalMessage!.trim().isNotEmpty;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is EmergencyContact &&
        other.id == id &&
        other.name == name &&
        other.relationship == relationship &&
        other.e164Phone == e164Phone &&
        other.telegramUsername == telegramUsername &&
        other.personalMessage == personalMessage &&
        other.updatedAt == updatedAt &&
        other.updatedByActorId == updatedByActorId;
  }

  @override
  int get hashCode => Object.hash(
        id,
        name,
        relationship,
        e164Phone,
        telegramUsername,
        personalMessage,
        updatedAt,
        updatedByActorId,
      );
}
