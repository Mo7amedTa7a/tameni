/// Immutable security audit trail entry for schedule & emergency contact edits.
class SecurityAuditLog {
  const SecurityAuditLog({
    required this.id,
    required this.action,
    required this.actorId,
    required this.timestamp,
    required this.summary,
  });

  final String id;
  final String action;
  final String actorId;
  final DateTime timestamp;
  final String summary;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is SecurityAuditLog &&
        other.id == id &&
        other.action == action &&
        other.actorId == actorId &&
        other.timestamp == timestamp &&
        other.summary == summary;
  }

  @override
  int get hashCode => Object.hash(id, action, actorId, timestamp, summary);
}
