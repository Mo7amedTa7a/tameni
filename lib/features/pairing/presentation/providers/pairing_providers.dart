import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tameni/core/utils/core_providers.dart';
import 'package:tameni/features/pairing/data/datasources/pairing_local_data_source.dart';
import 'package:tameni/features/pairing/data/repositories/pairing_repository_impl.dart';
import 'package:tameni/features/pairing/domain/entities/app_mode.dart';
import 'package:tameni/features/pairing/domain/entities/paired_session.dart';
import 'package:tameni/features/pairing/domain/entities/pairing_token.dart';
import 'package:tameni/features/pairing/domain/repositories/pairing_repository.dart';

final pairingLocalDataSourceProvider = Provider<PairingLocalDataSource>((ref) {
  return PairingLocalDataSource(
    secureStorage: ref.watch(secureStorageProvider),
  );
});

final pairingRepositoryProvider = Provider<PairingRepository>((ref) {
  return PairingRepositoryImpl(
    localDataSource: ref.watch(pairingLocalDataSourceProvider),
  );
});

class PairingState {
  const PairingState({
    required this.appMode,
    required this.activeToken,
    required this.pairedSession,
  });

  final AppMode appMode;
  final PairingToken? activeToken;
  final PairedSession? pairedSession;

  bool get isCaregiverVerified =>
      pairedSession != null && pairedSession!.isVerified;
}

final pairingControllerProvider =
    AsyncNotifierProvider<PairingController, PairingState>(
  PairingController.new,
);

/// Manages cryptographic OTP/QR pairing and dual-mode switching.
class PairingController extends AsyncNotifier<PairingState> {
  @override
  FutureOr<PairingState> build() async {
    return _load();
  }

  Future<PairingState> _load() async {
    final repo = ref.read(pairingRepositoryProvider);
    final mode = await repo.loadAppMode();
    final token = await repo.loadActiveToken();
    final session = await repo.loadPairedSession();
    return PairingState(
      appMode: mode,
      activeToken: token,
      pairedSession: session,
    );
  }

  Future<void> generateNewToken() async {
    final current = state.valueOrNull ?? await _load();
    final now = ref.read(clockProvider)();
    final token =
        await ref.read(pairingRepositoryProvider).generatePairingToken(now: now);
    state = AsyncData(
      PairingState(
        appMode: current.appMode,
        activeToken: token,
        pairedSession: current.pairedSession,
      ),
    );
  }

  Future<PairedSession> verifyOtp({
    required String otpCode,
    required String caregiverName,
  }) async {
    final current = state.valueOrNull ?? await _load();
    final now = ref.read(clockProvider)();
    final repo = ref.read(pairingRepositoryProvider);

    final session = await repo.verifyAndConsumeOtp(
      otpCode: otpCode,
      caregiverName: caregiverName,
      now: now,
    );
    final updatedToken = await repo.loadActiveToken();

    state = AsyncData(
      PairingState(
        appMode: current.appMode,
        activeToken: updatedToken,
        pairedSession: session,
      ),
    );
    return session;
  }

  Future<void> unpair() async {
    final current = state.valueOrNull ?? await _load();
    await ref.read(pairingRepositoryProvider).unpairSession();
    state = AsyncData(
      PairingState(
        appMode: current.appMode,
        activeToken: current.activeToken,
        pairedSession: null,
      ),
    );
  }

  Future<void> switchMode(AppMode mode) async {
    final current = state.valueOrNull ?? await _load();
    await ref.read(pairingRepositoryProvider).saveAppMode(mode);
    state = AsyncData(
      PairingState(
        appMode: mode,
        activeToken: current.activeToken,
        pairedSession: current.pairedSession,
      ),
    );
  }
}
