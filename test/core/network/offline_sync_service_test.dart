import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:tameni/core/constants/storage_keys.dart';
import 'package:tameni/core/network/tameni_api_client.dart';
import 'package:tameni/core/utils/secure_storage_service.dart';
import 'package:tameni/features/alarm_engine/data/datasources/check_in_local_data_source.dart';
import 'package:tameni/features/alarm_engine/data/repositories/check_in_state_repository_impl.dart';
import 'package:tameni/features/alarm_engine/data/services/remote_offline_sync_service.dart';
import 'package:tameni/features/alarm_engine/domain/entities/device_heartbeat.dart';

class _InMemorySecureStore implements SecureKeyValueStore {
  final Map<String, String> _backing = <String, String>{};

  @override
  Future<bool> containsKey({required String key}) async =>
      _backing.containsKey(key);

  @override
  Future<void> delete({required String key}) async => _backing.remove(key);

  @override
  Future<String?> read({required String key}) async => _backing[key];

  @override
  Future<void> write({required String key, required String value}) async {
    _backing[key] = value;
  }
}

class _FakeHttpClient extends http.BaseClient {
  bool simulateOffline = true;
  int registerCalls = 0;
  int syncCalls = 0;
  int heartbeatCalls = 0;
  String? lastAuthHeader;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    if (simulateOffline) {
      throw const SocketException('No internet connection');
    }

    final bodyBytes = await request.finalize().toBytes();
    final bodyString = utf8.decode(bodyBytes);
    lastAuthHeader = request.headers['Authorization'];

    if (request.url.path.endsWith('/auth/elder/register')) {
      registerCalls++;
      return http.StreamedResponse(
        Stream<List<int>>.value(
          utf8.encode(
            jsonEncode(<String, dynamic>{
              'elderId': 'elder-remote-1',
              'token': 'jwt-elder-secret-token',
            }),
          ),
        ),
        201,
      );
    }

    if (request.url.path.endsWith('/check-ins/sync')) {
      syncCalls++;
      final payload = jsonDecode(bodyString) as Map<String, dynamic>;
      final cycles = payload['cycles'] as List<dynamic>;
      final syncedIds = cycles
          .map((item) => (item as Map<String, dynamic>)['cycleId'] as String)
          .toList();
      return http.StreamedResponse(
        Stream<List<int>>.value(
          utf8.encode(
            jsonEncode(<String, dynamic>{
              'syncedCycleIds': syncedIds,
              'rateLimitedAlertCycleIds': const <String>[],
            }),
          ),
        ),
        200,
      );
    }

    if (request.url.path.endsWith('/heartbeat')) {
      heartbeatCalls++;
      return http.StreamedResponse(
        Stream<List<int>>.value(
          utf8.encode(jsonEncode(<String, dynamic>{'status': 'ok'})),
        ),
        200,
      );
    }

    return http.StreamedResponse(const Stream<List<int>>.empty(), 404);
  }
}

void main() {
  group('TameniApiClient HTTPS enforcement', () {
    test('rejects cleartext http:// URLs for non-loopback hosts', () {
      expect(
        () => TameniApiClient(baseUrl: 'http://api.tameni.app/api/v1'),
        throwsA(isA<InsecureTransportException>()),
      );

      final httpsClient = TameniApiClient(
        baseUrl: 'https://api.tameni.app/api/v1',
      );
      expect(httpsClient.isConfigured, isTrue);

      final devLoopbackClient = TameniApiClient(
        baseUrl: 'http://127.0.0.1:4000/api/v1',
        allowLoopbackHttpForDev: true,
      );
      expect(devLoopbackClient.isConfigured, isTrue);

      final defaultProductionClient = TameniApiClient();
      expect(defaultProductionClient.isConfigured, isTrue);
    });
  });

  group('RemoteOfflineSyncService', () {
    test('retains offline check-in queue on failure and flushes when online', () async {
      final store = _InMemorySecureStore();
      final localDataSource = CheckInLocalDataSource(secureStorage: store);
      final repo = CheckInStateRepositoryImpl(localDataSource: localDataSource);
      final fakeHttp = _FakeHttpClient();
      final apiClient = TameniApiClient(
        baseUrl: 'https://api.tameni.app/api/v1',
        httpClient: fakeHttp,
      );
      final syncService = RemoteOfflineSyncService(
        apiClient: apiClient,
        localDataSource: localDataSource,
        checkInRepository: repo,
        secureStorage: store,
      );

      final scheduled = DateTime.utc(2026, 12, 15, 9, 0);
      await repo.initializeOrRestoreCycle(
        cycleId: 'cycle-sync-1',
        scheduledAt: scheduled,
        now: DateTime.utc(2026, 12, 15, 8, 0),
      );
      await repo.triggerStage1(now: scheduled);
      await repo.acknowledgeCheckIn(now: DateTime.utc(2026, 12, 15, 9, 2));

      // 1. Offline attempt fails gracefully without losing queued cycle.
      fakeHttp.simulateOffline = true;
      final offlineResult = await syncService.syncPendingData(
        heartbeat: DeviceHeartbeat(
          batteryPercent: 45,
          isOnline: false,
          recordedAt: DateTime.utc(2026, 12, 15, 9, 2),
        ),
      );
      expect(offlineResult.succeeded, isFalse);
      expect(offlineResult.remainingPendingCount, 1);
      expect((await repo.loadPendingSyncQueue()).length, 1);

      // 2. Connectivity returns -> auto-registers, syncs queued cycle, clears queue.
      fakeHttp.simulateOffline = false;
      final onlineResult = await syncService.syncPendingData(
        heartbeat: DeviceHeartbeat(
          batteryPercent: 44,
          isOnline: true,
          recordedAt: DateTime.utc(2026, 12, 15, 9, 5),
        ),
      );
      expect(onlineResult.succeeded, isTrue);
      expect(onlineResult.syncedCyclesCount, 1);
      expect(onlineResult.remainingPendingCount, 0);
      expect(fakeHttp.registerCalls, 1);
      expect(fakeHttp.syncCalls, 1);
      expect(fakeHttp.heartbeatCalls, 1);
      expect(fakeHttp.lastAuthHeader, 'Bearer jwt-elder-secret-token');
      expect(await store.read(key: StorageKeys.elderDeviceId), 'elder-remote-1');
      expect(await repo.loadPendingSyncQueue(), isEmpty);
      expect((await repo.loadCurrentCycle())?.isPendingSync, isFalse);
    });
  });
}
