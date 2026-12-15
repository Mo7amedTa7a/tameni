import 'package:tameni/features/alarm_engine/domain/entities/escalation_stage.dart';

/// Privacy-by-Default rule restricting location sharing strictly to emergencies.
abstract final class PrivacyLocationGuard {
  /// Location may ONLY be transmitted when explicitly consented AND in an active escalation.
  static bool canTransmitLocation({
    required EscalationStage currentStage,
    required bool hasExplicitConsent,
  }) {
    return hasExplicitConsent && currentStage.isActiveEscalation;
  }
}
