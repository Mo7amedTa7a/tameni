/// Verified pairing link between an elder device and a caregiver account.
class PairedSession {
  const PairedSession({
    required this.sessionId,
    required this.caregiverId,
    required this.caregiverName,
    required this.pairedAt,
    required this.isVerified,
  });

  final String sessionId;
  final String caregiverId;
  final String caregiverName;
  final DateTime pairedAt;
  final bool isVerified;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is PairedSession &&
        other.sessionId == sessionId &&
        other.caregiverId == caregiverId &&
        other.caregiverName == caregiverName &&
        other.pairedAt == pairedAt &&
        other.isVerified == isVerified;
  }

  @override
  int get hashCode =>
      Object.hash(sessionId, caregiverId, caregiverName, pairedAt, isVerified);
}
