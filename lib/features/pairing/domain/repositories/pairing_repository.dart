import 'package:tameni/features/pairing/domain/entities/app_mode.dart';
import 'package:tameni/features/pairing/domain/entities/paired_session.dart';
import 'package:tameni/features/pairing/domain/entities/pairing_token.dart';

/// Contract for mode switching and cryptographic OTP/QR caregiver-elder pairing.
abstract interface class PairingRepository {
  Future<AppMode> loadAppMode();
  Future<void> saveAppMode(AppMode mode);

  Future<PairingToken?> loadActiveToken();
  Future<PairingToken> generatePairingToken({required DateTime now});

  /// Verifies [otpCode], enforces 10-min expiry & single-use, and saves [PairedSession].
  Future<PairedSession> verifyAndConsumeOtp({
    required String otpCode,
    required String caregiverName,
    required DateTime now,
  });

  Future<PairedSession?> loadPairedSession();
  Future<void> unpairSession();
}
