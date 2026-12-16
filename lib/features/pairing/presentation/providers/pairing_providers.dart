import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tameni/core/constants/storage_keys.dart';
import 'package:tameni/core/utils/core_providers.dart';
import 'package:tameni/features/alarm_engine/presentation/providers/alarm_engine_providers.dart';
import 'package:tameni/features/pairing/data/datasources/pairing_local_data_source.dart';
import 'package:tameni/features/pairing/data/models/paired_session_model.dart';
import 'package:tameni/features/pairing/data/models/pairing_token_model.dart';
import 'package:tameni/features/pairing/data/repositories/pairing_repository_impl.dart';
import 'package:tameni/features/pairing/domain/entities/app_mode.dart';
import 'package:tameni/features/pairing/domain/entities/paired_session.dart';
import 'package:tameni/features/pairing/domain/entities/pairing_token.dart';
import 'package:tameni/features/pairing/domain/exceptions/pairing_exception.dart';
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

/// Manages cryptographic OTP/QR pairing (local + remote MongoDB) and dual-mode switching.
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
    final apiClient = ref.read(tameniApiClientProvider);
    final localData = ref.read(pairingLocalDataSourceProvider);

    PairingToken? token;
    if (apiClient.isConfigured) {
      final elderToken = await _ensureElderRegistered();
      if (elderToken != null) {
        final remote =
            await apiClient.createRemotePairingToken(elderToken: elderToken);
        if (remote != null) {
          token = PairingToken(
            otpCode: remote.otpCode,
            qrPayload: remote.qrPayload,
            createdAt: now.toUtc(),
            expiresAt: remote.expiresAt,
            isUsed: false,
          );
          await localData.writeActiveToken(PairingTokenModel.fromDomain(token));
        }
      }
    }

    token ??=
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
    final localData = ref.read(pairingLocalDataSourceProvider);
    final store = ref.read(secureStorageProvider);
    final apiClient = ref.read(tameniApiClientProvider);

    PairedSession? session;
    final elderId = await store.read(key: StorageKeys.elderDeviceId);
    if (apiClient.isConfigured && elderId != null && elderId.isNotEmpty) {
      final result = await apiClient.verifyRemotePairingOtp(
        elderId: elderId,
        otpCode: otpCode.trim(),
        caregiverName: caregiverName.trim(),
      );

      if (result.statusCode == 409) {
        throw const PairingCodeAlreadyUsedException();
      }
      if (result.statusCode == 410) {
        throw const PairingCodeExpiredException();
      }
      if (result.statusCode == 400 || result.statusCode == 401) {
        throw const PairingCodeInvalidException();
      }

      if (result.session != null) {
        final verified = result.session!;
        await store.write(
          key: StorageKeys.caregiverAuthToken,
          value: verified.token,
        );
        final activeLocal = await localData.readActiveToken();
        if (activeLocal != null && activeLocal.otpCode == otpCode.trim()) {
          await localData.writeActiveToken(
            PairingTokenModel.fromDomain(activeLocal.toDomain().markUsed()),
          );
        }
        session = PairedSession(
          sessionId: 'sess_${now.toUtc().millisecondsSinceEpoch}',
          caregiverId: verified.caregiverId,
          caregiverName: verified.caregiverName,
          pairedAt: now.toUtc(),
          isVerified: true,
        );
        await localData.writePairedSession(
          PairedSessionModel.fromDomain(session),
        );
      }
    }

    session ??= await repo.verifyAndConsumeOtp(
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
    await ref
        .read(secureStorageProvider)
        .delete(key: StorageKeys.caregiverAuthToken);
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

  Future<String?> _ensureElderRegistered() async {
    final store = ref.read(secureStorageProvider);
    final existingId = await store.read(key: StorageKeys.elderDeviceId);
    final existingToken = await store.read(key: StorageKeys.authToken);
    if (existingId != null &&
        existingId.isNotEmpty &&
        existingToken != null &&
        existingToken.isNotEmpty) {
      return existingToken;
    }

    final registered = await ref
        .read(tameniApiClientProvider)
        .registerElderDevice(
          deviceName: 'Tameni Elder Device',
          existingElderId: existingId,
        );
    if (registered == null) {
      return null;
    }

    await store.write(
      key: StorageKeys.elderDeviceId,
      value: registered.elderId,
    );
    await store.write(key: StorageKeys.authToken, value: registered.token);
    return registered.token;
  }
}
