import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tameni/core/constants/storage_keys.dart';
import 'package:tameni/core/utils/core_providers.dart';
import 'package:tameni/core/utils/egyptian_national_id_validator.dart';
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
    this.isTokenSyncedRemotely = true,
    this.pairedElderName,
    this.pairedElderNationalIdMasked,
    this.linkedCaregiverNames = const <String>[],
  });

  final AppMode appMode;
  final PairingToken? activeToken;
  final PairedSession? pairedSession;
  final bool isTokenSyncedRemotely;
  final String? pairedElderName;
  final String? pairedElderNationalIdMasked;
  final List<String> linkedCaregiverNames;

  bool get isCaregiverVerified =>
      pairedSession != null && pairedSession!.isVerified;

  PairingState copyWith({
    AppMode? appMode,
    PairingToken? activeToken,
    bool clearActiveToken = false,
    PairedSession? pairedSession,
    bool clearPairedSession = false,
    bool? isTokenSyncedRemotely,
    String? pairedElderName,
    bool clearPairedElder = false,
    String? pairedElderNationalIdMasked,
    List<String>? linkedCaregiverNames,
  }) {
    return PairingState(
      appMode: appMode ?? this.appMode,
      activeToken: clearActiveToken ? null : (activeToken ?? this.activeToken),
      pairedSession:
          clearPairedSession ? null : (pairedSession ?? this.pairedSession),
      isTokenSyncedRemotely:
          isTokenSyncedRemotely ?? this.isTokenSyncedRemotely,
      pairedElderName:
          clearPairedElder ? null : (pairedElderName ?? this.pairedElderName),
      pairedElderNationalIdMasked: clearPairedElder
          ? null
          : (pairedElderNationalIdMasked ?? this.pairedElderNationalIdMasked),
      linkedCaregiverNames: linkedCaregiverNames ?? this.linkedCaregiverNames,
    );
  }
}

final pairingControllerProvider =
    AsyncNotifierProvider<PairingController, PairingState>(
  PairingController.new,
);

/// Manages cryptographic 2-phone OTP/QR/National-ID pairing (local + remote MongoDB) and dual-mode switching.
class PairingController extends AsyncNotifier<PairingState> {
  @override
  FutureOr<PairingState> build() async {
    return _load();
  }

  Future<PairingState> _load() async {
    final repo = ref.read(pairingRepositoryProvider);
    final store = ref.read(secureStorageProvider);
    final mode = await repo.loadAppMode();
    final token = await repo.loadActiveToken();
    final session = await repo.loadPairedSession();
    final pairedElderName = await store.read(key: StorageKeys.pairedElderName);
    final pairedElderNid =
        await store.read(key: StorageKeys.pairedElderNationalIdMasked);

    final initial = PairingState(
      appMode: mode,
      activeToken: token,
      pairedSession: session,
      pairedElderName: pairedElderName,
      pairedElderNationalIdMasked: pairedElderNid,
    );

    if (ref.read(tameniApiClientProvider).isConfigured) {
      unawaited(refreshLinkedCaregivers());
    }

    return initial;
  }

  Future<void> refreshLinkedCaregivers() async {
    final apiClient = ref.read(tameniApiClientProvider);
    if (!apiClient.isConfigured) return;

    final token =
        await ref.read(secureStorageProvider).read(key: StorageKeys.authToken);
    if (token == null || token.isEmpty) return;

    final list = await apiClient.fetchRemotePairingStatus(authToken: token);
    final names = list
        .map((c) => (c['name'] as String? ?? '').trim())
        .where((n) => n.isNotEmpty)
        .toList(growable: false);

    final current = state.valueOrNull;
    if (current != null) {
      state = AsyncData(current.copyWith(linkedCaregiverNames: names));
    }
  }

  void updateLinkedCaregiverNames(List<String> names) {
    final current = state.valueOrNull;
    if (current == null) return;
    state = AsyncData(current.copyWith(linkedCaregiverNames: names));
  }

  Future<void> generateNewToken() async {
    final current = state.valueOrNull ?? await _load();
    final now = ref.read(clockProvider)();
    final apiClient = ref.read(tameniApiClientProvider);
    final localData = ref.read(pairingLocalDataSourceProvider);

    PairingToken? token;
    var syncedRemotely = !apiClient.isConfigured;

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
          syncedRemotely = true;
        }
      }
    }

    token ??=
        await ref.read(pairingRepositoryProvider).generatePairingToken(now: now);

    state = AsyncData(
      current.copyWith(
        activeToken: token,
        isTokenSyncedRemotely: syncedRemotely,
      ),
    );
  }

  /// Verifies a 6-digit OTP across two separate phones (or same phone).
  /// Works with OTP alone, National ID + OTP, or pasted `tameni://pair?...` QR payload!
  Future<PairedSession> verifyOtp({
    required String otpCode,
    required String caregiverName,
    String? elderNationalId,
    String? qrPayload,
  }) async {
    final current = state.valueOrNull ?? await _load();
    final now = ref.read(clockProvider)();
    final repo = ref.read(pairingRepositoryProvider);
    final localData = ref.read(pairingLocalDataSourceProvider);
    final store = ref.read(secureStorageProvider);
    final apiClient = ref.read(tameniApiClientProvider);

    final trimmedQr = qrPayload?.trim();
    var normalizedOtp =
        EgyptianNationalIdValidator.normalizeArabicDigits(otpCode);
    final normalizedNid = elderNationalId != null &&
            elderNationalId.trim().isNotEmpty
        ? EgyptianNationalIdValidator.normalizeArabicDigits(elderNationalId)
        : null;

    if (trimmedQr != null &&
        trimmedQr.contains('tameni://pair') &&
        normalizedOtp.length != 6) {
      final parsedUri = Uri.tryParse(trimmedQr);
      final qrCode = parsedUri?.queryParameters['code'];
      if (qrCode != null) {
        normalizedOtp =
            EgyptianNationalIdValidator.normalizeArabicDigits(qrCode);
      }
    }

    PairedSession? session;
    String? pairedElderName = current.pairedElderName;
    String? pairedElderNid = current.pairedElderNationalIdMasked;

    if (apiClient.isConfigured) {
      final result = await apiClient.verifyRemotePairingOtp(
        otpCode: normalizedOtp,
        caregiverName: caregiverName.trim(),
        elderNationalId: normalizedNid,
        qrPayload: trimmedQr != null && trimmedQr.isNotEmpty ? trimmedQr : null,
      );

      if (result.statusCode == 409) {
        throw const PairingCodeAlreadyUsedException();
      }
      if (result.statusCode == 410) {
        throw const PairingCodeExpiredException();
      }
      if (result.statusCode == 400 ||
          result.statusCode == 401 ||
          result.statusCode == 404) {
        throw const PairingCodeInvalidException();
      }

      if (result.session != null) {
        final verified = result.session!;
        await store.write(
          key: StorageKeys.pairedElderId,
          value: verified.elderId,
        );
        pairedElderName = verified.elderDeviceName ?? 'هاتف كبير السن';
        await store.write(
          key: StorageKeys.pairedElderName,
          value: pairedElderName,
        );
        pairedElderNid = verified.elderNationalIdMasked;
        if (pairedElderNid != null && pairedElderNid.isNotEmpty) {
          await store.write(
            key: StorageKeys.pairedElderNationalIdMasked,
            value: pairedElderNid,
          );
        } else {
          await store.delete(key: StorageKeys.pairedElderNationalIdMasked);
        }
        await store.write(
          key: StorageKeys.caregiverAuthToken,
          value: verified.token,
        );

        final activeLocal = await localData.readActiveToken();
        if (activeLocal != null && activeLocal.otpCode == normalizedOtp) {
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
      } else {
        // Network failure (statusCode == 0): only allow local fallback if matching same-device token exists
        final activeLocal = await localData.readActiveToken();
        if (activeLocal != null && activeLocal.otpCode == normalizedOtp) {
          session = await repo.verifyAndConsumeOtp(
            otpCode: normalizedOtp,
            caregiverName: caregiverName.trim(),
            now: now,
          );
        } else {
          throw const PairingNetworkException();
        }
      }
    } else {
      session = await repo.verifyAndConsumeOtp(
        otpCode: normalizedOtp,
        caregiverName: caregiverName.trim(),
        now: now,
      );
    }

    final updatedToken = await repo.loadActiveToken();

    state = AsyncData(
      current.copyWith(
        activeToken: updatedToken,
        pairedSession: session,
        pairedElderName: pairedElderName,
        pairedElderNationalIdMasked: pairedElderNid,
      ),
    );
    return session;
  }

  Future<void> unpair() async {
    final current = state.valueOrNull ?? await _load();
    await ref.read(pairingRepositoryProvider).unpairSession();
    final store = ref.read(secureStorageProvider);
    await store.delete(key: StorageKeys.caregiverAuthToken);
    await store.delete(key: StorageKeys.pairedElderId);
    await store.delete(key: StorageKeys.pairedElderName);
    await store.delete(key: StorageKeys.pairedElderNationalIdMasked);
    state = AsyncData(
      current.copyWith(
        clearPairedSession: true,
        clearPairedElder: true,
      ),
    );
  }

  Future<void> switchMode(AppMode mode) async {
    final current = state.valueOrNull ?? await _load();
    await ref.read(pairingRepositoryProvider).saveAppMode(mode);
    state = AsyncData(current.copyWith(appMode: mode));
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

    var preferredDeviceName = 'هاتف كبير السن';
    final rawProfile = await store.read(key: StorageKeys.userProfileSnapshot);
    if (rawProfile != null && rawProfile.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawProfile) as Map<String, dynamic>;
        final fullName = (decoded['fullName'] as String? ?? '').trim();
        final deviceName = (decoded['deviceName'] as String? ?? '').trim();
        if (fullName.isNotEmpty) {
          preferredDeviceName = fullName;
        } else if (deviceName.isNotEmpty) {
          preferredDeviceName = deviceName;
        }
      } catch (_) {}
    }

    final registered = await ref
        .read(tameniApiClientProvider)
        .registerElderDevice(
          deviceName: preferredDeviceName,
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
