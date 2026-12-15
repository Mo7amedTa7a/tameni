import 'package:tameni/features/caregiver_dashboard/domain/entities/security_audit_log.dart';

/// JSON adapter for [SecurityAuditLog].
class SecurityAuditLogModel {
  const SecurityAuditLogModel({
    required this.id,
    required this.action,
    required this.actorId,
    required this.timestamp,
    required this.summary,
  });

  factory SecurityAuditLogModel.fromDomain(SecurityAuditLog entity) {
    return SecurityAuditLogModel(
      id: entity.id,
      action: entity.action,
      actorId: entity.actorId,
      timestamp: entity.timestamp.toUtc(),
      summary: entity.summary,
    );
  }

  factory SecurityAuditLogModel.fromJson(Map<String, dynamic> json) {
    return SecurityAuditLogModel(
      id: json['id'] as String,
      action: json['action'] as String,
      actorId: json['actorId'] as String,
      timestamp: DateTime.parse(json['timestamp'] as String).toUtc(),
      summary: json['summary'] as String,
    );
  }

  final String id;
  final String action;
  final String actorId;
  final DateTime timestamp;
  final String summary;

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'action': action,
      'actorId': actorId,
      'timestamp': timestamp.toUtc().toIso8601String(),
      'summary': summary,
    };
  }

  SecurityAuditLog toDomain() {
    return SecurityAuditLog(
      id: id,
      action: action,
      actorId: actorId,
      timestamp: timestamp,
      summary: summary,
    );
  }
}
