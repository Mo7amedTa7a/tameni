import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tameni/core/constants/storage_keys.dart';
import 'package:tameni/core/utils/core_providers.dart';
import 'package:tameni/core/utils/phone_sanitizer.dart';
import 'package:tameni/features/alarm_engine/presentation/providers/alarm_engine_providers.dart';
import 'package:tameni/features/pairing/presentation/providers/pairing_providers.dart';

class UserProfile {
  const UserProfile({
    this.deviceName = 'هاتف كبير السن',
    this.fullName = '',
    this.age,
    this.gender = '',
    this.phone,
  });

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      deviceName: json['deviceName'] as String? ?? 'هاتف كبير السن',
      fullName: json['fullName'] as String? ?? '',
      age: (json['age'] as num?)?.toInt(),
      gender: json['gender'] as String? ?? '',
      phone: json['phone'] as String?,
    );
  }

  final String deviceName;
  final String fullName;
  final int? age;
  final String gender;
  final String? phone;

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'deviceName': deviceName,
      'fullName': fullName,
      'age': age,
      'gender': gender,
      'phone': phone,
    };
  }
}

final accountControllerProvider =
    AsyncNotifierProvider<AccountController, UserProfile>(
  AccountController.new,
);

/// Manages profile edits, session logout revocation, and hard account deletion.
class AccountController extends AsyncNotifier<UserProfile> {
  @override
  FutureOr<UserProfile> build() async {
    final raw = await ref
        .read(secureStorageProvider)
        .read(key: StorageKeys.userProfileSnapshot);
    if (raw == null || raw.isEmpty) {
      return const UserProfile();
    }
    try {
      return UserProfile.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return const UserProfile();
    }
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

    final updated = UserProfile(
      deviceName: deviceName.trim().isEmpty ? 'هاتف كبير السن' : deviceName.trim(),
      fullName: fullName.trim(),
      age: age,
      gender: gender,
      phone: normalizedPhone,
    );

    final store = ref.read(secureStorageProvider);
    await store.write(
      key: StorageKeys.userProfileSnapshot,
      value: jsonEncode(updated.toJson()),
    );
    state = AsyncData(updated);

    final elderId = await store.read(key: StorageKeys.elderDeviceId);
    final token = (await store.read(key: StorageKeys.caregiverAuthToken)) ??
        (await store.read(key: StorageKeys.authToken));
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
    ref.invalidate(pairingControllerProvider);
    ref.invalidate(alarmEngineProvider);
  }
}

/// Real-time status snapshot fetcher for Caregiver Dashboard refresh.
final realtimeStatusProvider =
    FutureProvider<Map<String, dynamic>?>((ref) async {
  final store = ref.read(secureStorageProvider);
  final elderId = await store.read(key: StorageKeys.elderDeviceId);
  final token = (await store.read(key: StorageKeys.caregiverAuthToken)) ??
      (await store.read(key: StorageKeys.authToken));
  if (elderId == null || token == null) return null;
  return ref.read(tameniApiClientProvider).fetchRealtimeStatus(
        elderId: elderId,
        authToken: token,
      );
});
