import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tameni/core/constants/storage_keys.dart';
import 'package:tameni/core/utils/core_providers.dart';
import 'package:tameni/core/utils/egyptian_national_id_validator.dart';
import 'package:tameni/core/utils/phone_sanitizer.dart';
import 'package:tameni/features/alarm_engine/data/models/alarm_schedule_config_model.dart';
import 'package:tameni/features/alarm_engine/presentation/providers/alarm_engine_providers.dart';
import 'package:tameni/features/app_gate/presentation/providers/app_gate_providers.dart';
import 'package:tameni/features/pairing/domain/entities/app_mode.dart';
import 'package:tameni/features/pairing/presentation/providers/pairing_providers.dart';

class UserProfile {
  const UserProfile({
    this.deviceName = 'هاتف كبير السن',
    this.fullName = '',
    this.age,
    this.gender = '',
    this.phone,
    this.nationalIdMasked,
  });

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      deviceName: json['deviceName'] as String? ?? 'هاتف كبير السن',
      fullName: json['fullName'] as String? ?? '',
      age: (json['age'] as num?)?.toInt(),
      gender: json['gender'] as String? ?? '',
      phone: json['phone'] as String?,
      nationalIdMasked: json['nationalIdMasked'] as String?,
    );
  }

  final String deviceName;
  final String fullName;
  final int? age;
  final String gender;
  final String? phone;
  final String? nationalIdMasked;

  bool get hasNationalId =>
      nationalIdMasked != null && nationalIdMasked!.trim().isNotEmpty;

  UserProfile copyWith({
    String? deviceName,
    String? fullName,
    int? age,
    String? gender,
    String? phone,
    String? nationalIdMasked,
  }) {
    return UserProfile(
      deviceName: deviceName ?? this.deviceName,
      fullName: fullName ?? this.fullName,
      age: age ?? this.age,
      gender: gender ?? this.gender,
      phone: phone ?? this.phone,
      nationalIdMasked: nationalIdMasked ?? this.nationalIdMasked,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'deviceName': deviceName,
      'fullName': fullName,
      'age': age,
      'gender': gender,
      'phone': phone,
      'nationalIdMasked': nationalIdMasked,
    };
  }
}

enum NationalIdAuthOutcome {
  success,
  invalidNationalId,
  invalidPin,
  invalidName,
  invalidPhone,
  alreadyRegistered,
  invalidCredentials,
  accountBlocked,
  networkError,
}

final accountControllerProvider =
    AsyncNotifierProvider<AccountController, UserProfile>(
  AccountController.new,
);

/// Manages Egyptian National ID registration/login, profile edits, logout revocation, and hard account deletion.
class AccountController extends AsyncNotifier<UserProfile> {
  @override
  FutureOr<UserProfile> build() async {
    final store = ref.read(secureStorageProvider);
    final raw = await store.read(key: StorageKeys.userProfileSnapshot);
    final maskedNid = await store.read(key: StorageKeys.nationalIdMasked);
    if (raw == null || raw.isEmpty) {
      return UserProfile(nationalIdMasked: maskedNid);
    }
    try {
      final parsed = UserProfile.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
      );
      if (!parsed.hasNationalId && maskedNid != null && maskedNid.isNotEmpty) {
        return parsed.copyWith(nationalIdMasked: maskedNid);
      }
      return parsed;
    } catch (_) {
      return UserProfile(nationalIdMasked: maskedNid);
    }
  }

  Future<NationalIdAuthOutcome> registerWithNationalId({
    required String fullName,
    required String nationalId,
    required String pin,
    String? rawPhone,
    String? deviceName,
  }) async {
    final trimmedName = fullName.trim();
    if (trimmedName.isEmpty) {
      return NationalIdAuthOutcome.invalidName;
    }

    final nidCheck = EgyptianNationalIdValidator.validate(nationalId);
    if (!nidCheck.isValid || nidCheck.normalized == null) {
      return NationalIdAuthOutcome.invalidNationalId;
    }

    final normalizedPin = EgyptianNationalIdValidator.normalizeArabicDigits(pin);
    if (normalizedPin.length < 4 || normalizedPin.length > 32) {
      return NationalIdAuthOutcome.invalidPin;
    }

    String? normalizedPhone;
    if (rawPhone != null && rawPhone.trim().isNotEmpty) {
      normalizedPhone = PhoneSanitizer.sanitizeToE164(rawPhone);
      if (normalizedPhone == null) {
        return NationalIdAuthOutcome.invalidPhone;
      }
    }

    final store = ref.read(secureStorageProvider);
    final existingElderId = await store.read(key: StorageKeys.elderDeviceId);

    final result =
        await ref.read(tameniApiClientProvider).registerWithNationalId(
              fullName: trimmedName,
              nationalId: nidCheck.normalized!,
              pin: normalizedPin,
              phone: normalizedPhone,
              deviceName: deviceName?.trim().isNotEmpty == true
                  ? deviceName!.trim()
                  : trimmedName,
              existingElderId: existingElderId,
            );

    if (result.statusCode == 409) {
      return NationalIdAuthOutcome.alreadyRegistered;
    }
    if (result.statusCode == 400) {
      return NationalIdAuthOutcome.invalidNationalId;
    }
    if (!result.isSuccess) {
      return NationalIdAuthOutcome.networkError;
    }

    await _applyAuthenticatedAccount(
      elderId: result.elderId!,
      token: result.token!,
      deviceName: result.deviceName ?? trimmedName,
      nationalIdMasked: result.nationalIdMasked ?? nidCheck.masked,
      profileMap: result.profile,
      scheduleMap: result.schedule,
      fallbackFullName: trimmedName,
      fallbackAge: nidCheck.age,
      fallbackGender: nidCheck.gender ?? '',
      fallbackPhone: normalizedPhone,
    );
    return NationalIdAuthOutcome.success;
  }

  Future<NationalIdAuthOutcome> loginWithNationalId({
    required String nationalId,
    required String pin,
  }) async {
    final nidCheck = EgyptianNationalIdValidator.validate(nationalId);
    if (!nidCheck.isValid || nidCheck.normalized == null) {
      return NationalIdAuthOutcome.invalidNationalId;
    }

    final normalizedPin = EgyptianNationalIdValidator.normalizeArabicDigits(pin);
    if (normalizedPin.length < 4) {
      return NationalIdAuthOutcome.invalidPin;
    }

    final result = await ref.read(tameniApiClientProvider).loginWithNationalId(
          nationalId: nidCheck.normalized!,
          pin: normalizedPin,
        );

    if (result.isBlocked || result.statusCode == 403) {
      await ref
          .read(appGateProvider.notifier)
          .setAccountBlocked(result.blockedReason);
      return NationalIdAuthOutcome.accountBlocked;
    }
    if (result.statusCode == 401) {
      return NationalIdAuthOutcome.invalidCredentials;
    }
    if (result.statusCode == 400) {
      return NationalIdAuthOutcome.invalidNationalId;
    }
    if (!result.isSuccess) {
      return NationalIdAuthOutcome.networkError;
    }

    await _applyAuthenticatedAccount(
      elderId: result.elderId!,
      token: result.token!,
      deviceName: result.deviceName ?? 'هاتف كبير السن',
      nationalIdMasked: result.nationalIdMasked ?? nidCheck.masked,
      profileMap: result.profile,
      scheduleMap: result.schedule,
      fallbackFullName: '',
      fallbackAge: nidCheck.age,
      fallbackGender: nidCheck.gender ?? '',
      fallbackPhone: null,
    );
    return NationalIdAuthOutcome.success;
  }

  Future<void> _applyAuthenticatedAccount({
    required String elderId,
    required String token,
    required String deviceName,
    required String? nationalIdMasked,
    required Map<String, dynamic>? profileMap,
    required Map<String, dynamic>? scheduleMap,
    required String fallbackFullName,
    required int? fallbackAge,
    required String fallbackGender,
    required String? fallbackPhone,
  }) async {
    final store = ref.read(secureStorageProvider);
    await store.write(key: StorageKeys.elderDeviceId, value: elderId);
    await store.write(key: StorageKeys.authToken, value: token);
    if (nationalIdMasked != null && nationalIdMasked.isNotEmpty) {
      await store.write(
        key: StorageKeys.nationalIdMasked,
        value: nationalIdMasked,
      );
    }
    await store.delete(key: StorageKeys.accountBlockedReason);
    await ref.read(appGateProvider.notifier).clearAccountBlocked();

    final updatedProfile = UserProfile(
      deviceName: deviceName,
      fullName: (profileMap?['fullName'] as String?) ?? fallbackFullName,
      age: (profileMap?['age'] as num?)?.toInt() ?? fallbackAge,
      gender: (profileMap?['gender'] as String?) ?? fallbackGender,
      phone: (profileMap?['phone'] as String?) ?? fallbackPhone,
      nationalIdMasked: nationalIdMasked,
    );

    await store.write(
      key: StorageKeys.userProfileSnapshot,
      value: jsonEncode(updatedProfile.toJson()),
    );
    state = AsyncData(updatedProfile);

    if (scheduleMap != null) {
      try {
        final scheduleDomain =
            AlarmScheduleConfigModel.fromJson(scheduleMap).toDomain();
        await ref
            .read(alarmScheduleLocalDataSourceProvider)
            .writeSchedule(scheduleDomain);
        await ref
            .read(alarmEngineProvider.notifier)
            .applyUpdatedSchedule(scheduleDomain);
      } catch (_) {
        // Keep existing local schedule if server payload is incomplete.
      }
    }

    ref.invalidate(pairingControllerProvider);
  }

  Future<void> saveProfile({
    required String deviceName,
    required String fullName,
    int? age,
    String gender = '',
    String? rawPhone,
  }) async {
    String? normalizedPhone;
    if (rawPhone != null && rawPhone.trim().isNotEmpty) {
      normalizedPhone = PhoneSanitizer.sanitizeToE164(rawPhone);
      if (normalizedPhone == null) {
        throw const FormatException('INVALID_E164_PHONE');
      }
    }

    final existingMasked = state.valueOrNull?.nationalIdMasked ??
        await ref
            .read(secureStorageProvider)
            .read(key: StorageKeys.nationalIdMasked);

    final updated = UserProfile(
      deviceName:
          deviceName.trim().isEmpty ? 'هاتف كبير السن' : deviceName.trim(),
      fullName: fullName.trim(),
      age: age,
      gender: gender,
      phone: normalizedPhone,
      nationalIdMasked: existingMasked,
    );

    final store = ref.read(secureStorageProvider);
    await store.write(
      key: StorageKeys.userProfileSnapshot,
      value: jsonEncode(updated.toJson()),
    );
    state = AsyncData(updated);

    final activeMode =
        ref.read(pairingControllerProvider).valueOrNull?.appMode ??
            AppMode.elder;
    final elderId = activeMode == AppMode.caregiver
        ? ((await store.read(key: StorageKeys.pairedElderId)) ??
            (await store.read(key: StorageKeys.elderDeviceId)))
        : (await store.read(key: StorageKeys.elderDeviceId));
    final token = activeMode == AppMode.caregiver
        ? ((await store.read(key: StorageKeys.caregiverAuthToken)) ??
            (await store.read(key: StorageKeys.authToken)))
        : (await store.read(key: StorageKeys.authToken));
    if (elderId != null && token != null) {
      unawaited(
        ref.read(tameniApiClientProvider).updateRemoteProfile(
              elderId: elderId,
              authToken: token,
              deviceName: updated.deviceName,
              fullName: updated.fullName,
              age: updated.age,
              gender: updated.gender,
              phone: updated.phone,
            ),
      );
    }
  }

  Future<void> logoutCurrentSession() async {
    final store = ref.read(secureStorageProvider);
    final token = (await store.read(key: StorageKeys.caregiverAuthToken)) ??
        (await store.read(key: StorageKeys.authToken));
    if (token != null && token.isNotEmpty) {
      await ref.read(tameniApiClientProvider).logoutRemoteSession(
            authToken: token,
          );
    }
    await store.delete(key: StorageKeys.caregiverAuthToken);
    await store.delete(key: StorageKeys.authToken);
    await store.delete(key: StorageKeys.pairedElderId);
    await store.delete(key: StorageKeys.pairedElderName);
    await store.delete(key: StorageKeys.pairedElderNationalIdMasked);
    await store.delete(key: StorageKeys.accountBlockedReason);
    await ref.read(appGateProvider.notifier).clearAccountBlocked();
    await ref.read(pairingControllerProvider.notifier).unpair();
  }

  Future<void> deleteAccountPermanently() async {
    final store = ref.read(secureStorageProvider);
    final token = (await store.read(key: StorageKeys.authToken)) ??
        (await store.read(key: StorageKeys.caregiverAuthToken));
    if (token != null && token.isNotEmpty) {
      await ref.read(tameniApiClientProvider).deleteRemoteAccount(
            authToken: token,
          );
    }

    for (final key in const <String>[
      StorageKeys.activeCheckInCycle,
      StorageKeys.pendingSyncCycles,
      StorageKeys.alarmScheduleConfig,
      StorageKeys.latestDeviceHeartbeat,
      StorageKeys.checkInHistoryLogs,
      StorageKeys.securityAuditLogs,
      StorageKeys.activePairingToken,
      StorageKeys.locationConsentEnabled,
      StorageKeys.lastEmergencyAlertAt,
      StorageKeys.authToken,
      StorageKeys.pairingSession,
      StorageKeys.elderDeviceId,
      StorageKeys.pairedElderId,
      StorageKeys.pairedElderName,
      StorageKeys.pairedElderNationalIdMasked,
      StorageKeys.nationalIdMasked,
      StorageKeys.accountBlockedReason,
      StorageKeys.caregiverAuthToken,
      StorageKeys.registeredFcmToken,
      StorageKeys.emergencyContacts,
      StorageKeys.biometricLockEnabled,
      StorageKeys.activeSosAlert,
      StorageKeys.sosDailyTimestamps,
      StorageKeys.sosBroadcastEnabled,
      StorageKeys.sosSharePhoneEnabled,
      StorageKeys.userProfileSnapshot,
    ]) {
      await store.delete(key: key);
    }

    state = const AsyncData(UserProfile());
    await ref.read(appGateProvider.notifier).clearAccountBlocked();
    ref.invalidate(pairingControllerProvider);
    ref.invalidate(alarmEngineProvider);
  }
}

/// Real-time status snapshot fetcher for Caregiver Dashboard refresh.
final realtimeStatusProvider =
    FutureProvider<Map<String, dynamic>?>((ref) async {
  final store = ref.read(secureStorageProvider);
  final elderId = (await store.read(key: StorageKeys.pairedElderId)) ??
      (await store.read(key: StorageKeys.elderDeviceId));
  final token = (await store.read(key: StorageKeys.caregiverAuthToken)) ??
      (await store.read(key: StorageKeys.authToken));
  if (elderId == null || token == null) return null;
  return ref.read(tameniApiClientProvider).fetchRealtimeStatus(
        elderId: elderId,
        authToken: token,
      );
});
