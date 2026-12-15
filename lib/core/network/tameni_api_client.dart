import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:tameni/core/constants/api_constants.dart';
import 'package:tameni/core/utils/app_logger.dart';
import 'package:tameni/features/alarm_engine/data/models/check_in_cycle_model.dart';
import 'package:tameni/features/alarm_engine/data/models/device_heartbeat_model.dart';

/// Thrown when a cleartext `http://` URL is configured outside safe dev loopback.
class InsecureTransportException implements Exception {
  const InsecureTransportException(this.url);
  final String url;

  @override
  String toString() =>
      'InsecureTransportException: HTTPS is required (rejected "$url")';
}

/// Returned when registering the elder device with the Express backend.
class RegisteredElderCredentials {
  const RegisteredElderCredentials({
    required this.elderId,
    required this.token,
  });

  final String elderId;
  final String token;
}

/// HTTPS-enforced REST client for Tameni Node.js (Express) backend sync.
class TameniApiClient {
  TameniApiClient({
    String baseUrl = ApiConstants.defaultApiBaseUrl,
    bool allowLoopbackHttpForDev = ApiConstants.allowLoopbackHttpForDev,
    http.Client? httpClient,
  })  : _baseUrl = _validateAndNormalizeBaseUrl(
          baseUrl,
          allowLoopbackHttpForDev: allowLoopbackHttpForDev,
        ),
        _httpClient = httpClient ?? http.Client();

  static const String _logTag = 'TameniApiClient';
  final String _baseUrl;
  final http.Client _httpClient;

  bool get isConfigured => _baseUrl.isNotEmpty;

  static String _validateAndNormalizeBaseUrl(
    String rawUrl, {
    required bool allowLoopbackHttpForDev,
  }) {
    final trimmed = rawUrl.trim();
    if (trimmed.isEmpty) {
      return '';
    }

    final uri = Uri.tryParse(trimmed);
    if (uri == null || !uri.hasScheme || uri.host.isEmpty) {
      throw ArgumentError.value(rawUrl, 'baseUrl', 'Invalid backend URL');
    }

    final scheme = uri.scheme.toLowerCase();
    final host = uri.host.toLowerCase();
    final isLoopback =
        host == '127.0.0.1' || host == 'localhost' || host == '10.0.2.2';

    if (scheme != 'https' && !(allowLoopbackHttpForDev && scheme == 'http' && isLoopback)) {
      throw InsecureTransportException(trimmed);
    }

    return trimmed.endsWith('/')
        ? trimmed.substring(0, trimmed.length - 1)
        : trimmed;
  }

  Future<RegisteredElderCredentials?> registerElderDevice({
    required String deviceName,
    String? existingElderId,
  }) async {
    if (!isConfigured) return null;

    try {
      final response = await _httpClient
          .post(
            Uri.parse('$_baseUrl/auth/elder/register'),
            headers: const <String, String>{
              'Content-Type': 'application/json',
            },
            body: jsonEncode(<String, dynamic>{
              'deviceName': deviceName,
              'elderId': ?existingElderId,
            }),
          )
          .timeout(ApiConstants.httpTimeout);

      if (response.statusCode < 200 || response.statusCode >= 300) {
        AppLogger.warning(
          _logTag,
          'Elder registration failed with status ${response.statusCode}',
        );
        return null;
      }

      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      final elderId = decoded['elderId'] as String?;
      final token = decoded['token'] as String?;
      if (elderId == null || token == null) {
        return null;
      }
      return RegisteredElderCredentials(elderId: elderId, token: token);
    } catch (error, stackTrace) {
      AppLogger.error(
        _logTag,
        'Error registering elder device with backend',
        error: error,
        stackTrace: stackTrace,
      );
      return null;
    }
  }

  /// Uploads offline-queued check-in cycles and returns IDs confirmed by server.
  Future<List<String>> syncCheckInCycles({
    required String elderId,
    required String authToken,
    required List<CheckInCycleModel> cycles,
  }) async {
    if (!isConfigured || cycles.isEmpty) {
      return const <String>[];
    }

    try {
      final response = await _httpClient
          .post(
            Uri.parse('$_baseUrl/elders/$elderId/check-ins/sync'),
            headers: <String, String>{
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $authToken',
            },
            body: jsonEncode(<String, dynamic>{
              'cycles': cycles.map((c) => c.toJson()).toList(growable: false),
            }),
          )
          .timeout(ApiConstants.httpTimeout);

      if (response.statusCode < 200 || response.statusCode >= 300) {
        AppLogger.warning(
          _logTag,
          'Check-in sync failed with status ${response.statusCode}',
        );
        return const <String>[];
      }

      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      final synced = decoded['syncedCycleIds'] as List<dynamic>? ?? const [];
      return synced.whereType<String>().toList(growable: false);
    } catch (error, stackTrace) {
      AppLogger.error(
        _logTag,
        'Failed to sync pending check-in cycles',
        error: error,
        stackTrace: stackTrace,
      );
      return const <String>[];
    }
  }

  Future<bool> sendHeartbeat({
    required String elderId,
    required String authToken,
    required DeviceHeartbeatModel heartbeat,
  }) async {
    if (!isConfigured) return false;

    try {
      final response = await _httpClient
          .post(
            Uri.parse('$_baseUrl/elders/$elderId/heartbeat'),
            headers: <String, String>{
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $authToken',
            },
            body: jsonEncode(heartbeat.toJson()),
          )
          .timeout(ApiConstants.httpTimeout);

      return response.statusCode >= 200 && response.statusCode < 300;
    } catch (error, stackTrace) {
      AppLogger.error(
        _logTag,
        'Failed to send device heartbeat',
        error: error,
        stackTrace: stackTrace,
      );
      return false;
    }
  }
}
