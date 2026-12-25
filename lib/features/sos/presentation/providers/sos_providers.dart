import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tameni/core/constants/storage_keys.dart';
import 'package:tameni/core/utils/app_logger.dart';
import 'package:tameni/core/utils/core_providers.dart';
import 'package:tameni/features/alarm_engine/presentation/providers/alarm_engine_providers.dart';
import 'package:tameni/features/caregiver_dashboard/presentation/providers/caregiver_providers.dart';
import 'package:tameni/features/sos/data/datasources/sos_local_data_source.dart';
import 'package:tameni/features/sos/data/services/geolocator_emergency_location_service.dart';
import 'package:tameni/features/sos/domain/entities/active_sos_alert.dart';
import 'package:tameni/features/sos/domain/entities/nearby_sos_alert.dart';
import 'package:tameni/features/sos/domain/services/emergency_location_service.dart';
import 'package:tameni/features/sos/domain/services/sos_quota_service.dart';

final sosLocalDataSourceProvider = Provider<SosLocalDataSource>((ref) {
  return SosLocalDataSource(
    secureStorage: ref.watch(secureStorageProvider),
  );
});

final emergencyLocationServiceProvider =
    Provider<EmergencyLocationService>((ref) {
  return const GeolocatorEmergencyLocationService();
});

final sosQuotaServiceProvider = Provider<SosQuotaService>((ref) {
  return const SosQuotaService(maxPerDay: 2);
});

enum SosTriggerOutcome { triggered, quotaExceeded }

class SosState {
  const SosState({
    required this.activeSos,
    required this.usedToday,
    required this.remainingDailyQuota,
    required this.broadcastToNearby,
    required this.sharePhoneWithNearby,
    required this.nearbyAlerts,
    this.isLoadingNearby = false,
  });

  final ActiveSosAlert? activeSos;
  final int usedToday;
  final int remainingDailyQuota;
  final bool broadcastToNearby;
  final bool sharePhoneWithNearby;
  final List<NearbySosAlert> nearbyAlerts;
  final bool isLoadingNearby;

  bool get hasActiveSos => activeSos != null;
  bool get canTriggerSos => remainingDailyQuota > 0;

  SosState copyWith({
    ActiveSosAlert? activeSos,
    bool clearActiveSos = false,
    int? usedToday,
    int? remainingDailyQuota,
    bool? broadcastToNearby,
    bool? sharePhoneWithNearby,
    List<NearbySosAlert>? nearbyAlerts,
    bool? isLoadingNearby,
  }) {
    return SosState(
      activeSos: clearActiveSos ? null : (activeSos ?? this.activeSos),
      usedToday: usedToday ?? this.usedToday,
      remainingDailyQuota: remainingDailyQuota ?? this.remainingDailyQuota,
      broadcastToNearby: broadcastToNearby ?? this.broadcastToNearby,
      sharePhoneWithNearby: sharePhoneWithNearby ?? this.sharePhoneWithNearby,
      nearbyAlerts: nearbyAlerts ?? this.nearbyAlerts,
      isLoadingNearby: isLoadingNearby ?? this.isLoadingNearby,
    );
  }
}

final sosControllerProvider =
    AsyncNotifierProvider<SosController, SosState>(SosController.new);

/// Manages Instant SOS (3s countdown, 2/day quota, idempotency) and Nearby SOS.
class SosController extends AsyncNotifier<SosState> {
  static const String _logTag = 'SosController';

  @override
  FutureOr<SosState> build() async {
    return _loadState();
  }

  Future<SosState> _loadState() async {
    final now = ref.read(clockProvider)().toUtc();
    final local = ref.read(sosLocalDataSourceProvider);
    final quota = ref.read(sosQuotaServiceProvider);

    var active = await local.readActiveSos();
    if (active != null && active.isExpired(now)) {
      await local.writeActiveSos(null);
      active = null;
    }

    final rawTimestamps = await local.readDailyTimestamps();
    final recentTimestamps = quota.filterLast24Hours(rawTimestamps, now);
    final broadcast = await local.readBroadcastEnabled();
    final sharePhone = await local.readSharePhoneEnabled();

    return SosState(
      activeSos: active,
      usedToday: quota.usedToday(recentTimestamps, now),
      remainingDailyQuota: quota.remainingToday(recentTimestamps, now),
      broadcastToNearby: broadcast,
      sharePhoneWithNearby: broadcast && sharePhone,
      nearbyAlerts: const <NearbySosAlert>[],
    );
  }

  Future<SosTriggerOutcome> triggerInstantSos({String source = 'app'}) async {
    final current = state.valueOrNull ?? await _loadState();
    final now = ref.read(clockProvider)().toUtc();
    final local = ref.read(sosLocalDataSourceProvider);
    final quota = ref.read(sosQuotaServiceProvider);
    final recentTimestamps =
        quota.filterLast24Hours(await local.readDailyTimestamps(), now);

    if (!quota.canTrigger(recentTimestamps, now)) {
      state = AsyncData(
        current.copyWith(
          usedToday: quota.usedToday(recentTimestamps, now),
          remainingDailyQuota: 0,
        ),
      );
      return SosTriggerOutcome.quotaExceeded;
    }

    final feedback = ref.read(alarmFeedbackServiceProvider);
    unawaited(feedback.playUrgentAlarm());

    final hasLocationConsent =
        await ref.read(caregiverRepositoryProvider).loadLocationConsent();
    final coords = await ref
        .read(emergencyLocationServiceProvider)
        .captureLocationForActiveEmergency(
          hasExplicitConsent: hasLocationConsent || current.broadcastToNearby,
          isEmergencyActive: true,
        );

    final idempotencyKey = 'sos_${now.microsecondsSinceEpoch}';
    var sosId = 'sos_local_${now.millisecondsSinceEpoch}';
    var expiresAt = now.add(const Duration(hours: 1));
    String? statusUrl;

    try {
      final creds = await _ensureElderToken();
      if (creds != null) {
        final remote = await ref.read(tameniApiClientProvider).triggerInstantSos(
              elderId: creds.elderId,
              elderToken: creds.token,
              idempotencyKey: idempotencyKey,
              source: source,
              latitude: coords?.latitude,
              longitude: coords?.longitude,
              broadcastToNearby: current.broadcastToNearby,
              sharePhoneWithNearby: current.sharePhoneWithNearby,
            );
        if (remote.statusCode == 429) {
          return SosTriggerOutcome.quotaExceeded;
        }
        final sosJson = remote.body?['sos'] as Map<String, dynamic>?;
        if (sosJson != null && sosJson['sosId'] is String) {
          sosId = sosJson['sosId'] as String;
          if (sosJson['expiresAt'] is String) {
            expiresAt = DateTime.parse(sosJson['expiresAt'] as String).toUtc();
          }
          statusUrl = (remote.body?['statusUrl'] ?? sosJson['statusUrl'])
              as String?;
        }
      }
    } catch (error, stackTrace) {
      AppLogger.error(
        _logTag,
        'Remote SOS sync failed; activating local SOS state safely',
        error: error,
        stackTrace: stackTrace,
      );
    }

    final activeAlert = ActiveSosAlert(
      sosId: sosId,
      startedAt: now,
      expiresAt: expiresAt,
      source: source,
      broadcastToNearby: current.broadcastToNearby,
      sharePhoneWithNearby: current.sharePhoneWithNearby,
      statusUrl: statusUrl,
      latitude: coords?.latitude,
      longitude: coords?.longitude,
    );

    final updatedTimestamps = <DateTime>[...recentTimestamps, now];
    await local.writeActiveSos(activeAlert);
    await local.writeDailyTimestamps(updatedTimestamps);

    state = AsyncData(
      current.copyWith(
        activeSos: activeAlert,
        usedToday: quota.usedToday(updatedTimestamps, now),
        remainingDailyQuota: quota.remainingToday(updatedTimestamps, now),
      ),
    );
    return SosTriggerOutcome.triggered;
  }

  Future<void> resolveActiveSos() async {
    final current = state.valueOrNull ?? await _loadState();
    final active = current.activeSos;
    if (active == null) return;

    final feedback = ref.read(alarmFeedbackServiceProvider);
    await feedback.stopAlarm();
    await feedback.playConfirmationFeedback();

    try {
      final creds = await _ensureElderToken();
      if (creds != null && !active.sosId.startsWith('sos_local_')) {
        await ref.read(tameniApiClientProvider).resolveActiveSos(
              elderId: creds.elderId,
              elderToken: creds.token,
              sosId: active.sosId,
            );
      }
    } catch (error, stackTrace) {
      AppLogger.error(
        _logTag,
        'Failed resolving SOS on server; cleared locally',
        error: error,
        stackTrace: stackTrace,
      );
    }

    await ref.read(sosLocalDataSourceProvider).writeActiveSos(null);
    state = AsyncData(current.copyWith(clearActiveSos: true));
  }

  Future<void> updateNearbyBroadcastSettings({
    required bool broadcastToNearby,
    required bool sharePhoneWithNearby,
  }) async {
    final current = state.valueOrNull ?? await _loadState();
    final effectiveSharePhone = broadcastToNearby && sharePhoneWithNearby;
    final local = ref.read(sosLocalDataSourceProvider);
    await local.writeBroadcastEnabled(broadcastToNearby);
    await local.writeSharePhoneEnabled(effectiveSharePhone);

    state = AsyncData(
      current.copyWith(
        broadcastToNearby: broadcastToNearby,
        sharePhoneWithNearby: effectiveSharePhone,
      ),
    );

    unawaited(
      _syncBroadcastRemote(
        broadcastToNearby: broadcastToNearby,
        sharePhoneWithNearby: effectiveSharePhone,
      ),
    );
  }

  Future<void> refreshNearbyAlerts({
    double? overrideLatitude,
    double? overrideLongitude,
  }) async {
    final current = state.valueOrNull ?? await _loadState();
    state = AsyncData(current.copyWith(isLoadingNearby: true));

    try {
      final creds = await _ensureAnyAuthToken();
      double? lat = overrideLatitude;
      double? lng = overrideLongitude;
      if (lat == null || lng == null) {
        final coords = await ref
            .read(emergencyLocationServiceProvider)
            .captureOneShotUserRequestedLocation();
        lat = coords?.latitude;
        lng = coords?.longitude;
      }

      if (creds == null || lat == null || lng == null) {
        state = AsyncData(
          current.copyWith(
            nearbyAlerts: const <NearbySosAlert>[],
            isLoadingNearby: false,
          ),
        );
        return;
      }

      final rawList = await ref
          .read(tameniApiClientProvider)
          .fetchNearbySosAlerts(
            authToken: creds.token,
            latitude: lat,
            longitude: lng,
          );
      final parsed = rawList
          .map(NearbySosAlert.fromJson)
          .toList(growable: false);
      state = AsyncData(
        current.copyWith(nearbyAlerts: parsed, isLoadingNearby: false),
      );
    } catch (error, stackTrace) {
      AppLogger.error(
        _logTag,
        'Failed loading nearby SOS alerts',
        error: error,
        stackTrace: stackTrace,
      );
      state = AsyncData(current.copyWith(isLoadingNearby: false));
    }
  }

  Future<bool> reportNearbySos({
    required String sosId,
    String reason = 'suspected_false_alarm',
  }) async {
    final creds = await _ensureAnyAuthToken();
    if (creds == null) return false;
    final reported = await ref.read(tameniApiClientProvider).reportNearbySosAbuse(
          authToken: creds.token,
          sosId: sosId,
          reason: reason,
        );
    if (reported) {
      final current = state.valueOrNull;
      if (current != null) {
        state = AsyncData(
          current.copyWith(
            nearbyAlerts: current.nearbyAlerts
                .where((a) => a.sosId != sosId)
                .toList(growable: false),
          ),
        );
      }
    }
    return reported;
  }

  Future<({String elderId, String token})?> _ensureElderToken() async {
    final api = ref.read(tameniApiClientProvider);
    if (!api.isConfigured) return null;
    final store = ref.read(secureStorageProvider);
    final elderId = await store.read(key: StorageKeys.elderDeviceId);
    final token = await store.read(key: StorageKeys.authToken);
    if (elderId != null &&
        elderId.isNotEmpty &&
        token != null &&
        token.isNotEmpty) {
      return (elderId: elderId, token: token);
    }
    final registered = await api.registerElderDevice(
      deviceName: 'Tameni Elder Device',
      existingElderId: elderId,
    );
    if (registered == null) return null;
    await store.write(key: StorageKeys.elderDeviceId, value: registered.elderId);
    await store.write(key: StorageKeys.authToken, value: registered.token);
    return (elderId: registered.elderId, token: registered.token);
  }

  Future<({String elderId, String token})?> _ensureAnyAuthToken() async {
    final store = ref.read(secureStorageProvider);
    final caregiverToken = await store.read(key: StorageKeys.caregiverAuthToken);
    final pairedElderId = await store.read(key: StorageKeys.pairedElderId);
    final elderId = pairedElderId ?? await store.read(key: StorageKeys.elderDeviceId);
    if (elderId != null &&
        elderId.isNotEmpty &&
        caregiverToken != null &&
        caregiverToken.isNotEmpty) {
      return (elderId: elderId, token: caregiverToken);
    }
    return _ensureElderToken();
  }

  Future<void> _syncBroadcastRemote({
    required bool broadcastToNearby,
    required bool sharePhoneWithNearby,
  }) async {
    final creds = await _ensureAnyAuthToken();
    if (creds == null) return;
    await ref.read(tameniApiClientProvider).updateSosBroadcastSettings(
          elderId: creds.elderId,
          authToken: creds.token,
          broadcastToNearby: broadcastToNearby,
          sharePhoneWithNearby: sharePhoneWithNearby,
        );
  }
}
