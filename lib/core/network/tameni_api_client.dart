import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:tameni/core/constants/api_constants.dart';
import 'package:tameni/core/utils/app_logger.dart';
import 'package:tameni/features/alarm_engine/data/models/alarm_schedule_config_model.dart';
import 'package:tameni/features/alarm_engine/data/models/check_in_cycle_model.dart';
import 'package:tameni/features/alarm_engine/data/models/device_heartbeat_model.dart';
import 'package:tameni/features/caregiver_dashboard/data/models/emergency_contact_model.dart';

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

class RemotePairingTokenResponse {
  const RemotePairingTokenResponse({
    required this.elderId,
    required this.otpCode,
    required this.qrPayload,
    required this.expiresAt,
  });

  final String elderId;
  final String otpCode;
  final String qrPayload;
  final DateTime expiresAt;
}

class RemoteVerifiedCaregiver {
  const RemoteVerifiedCaregiver({
    required this.caregiverId,
    required this.elderId,
    required this.caregiverName,
    required this.token,
    this.elderDeviceName,
    this.elderNationalIdMasked,
  });

  final String caregiverId;
  final String elderId;
  final String caregiverName;
  final String token;
  final String? elderDeviceName;
  final String? elderNationalIdMasked;
}

class NationalIdAuthResult {
  const NationalIdAuthResult({
    required this.statusCode,
    this.elderId,
    this.deviceName,
    this.token,
    this.nationalIdMasked,
    this.profile,
    this.schedule,
    this.isBlocked = false,
    this.blockedReason = '',
    this.errorCode,
  });

  final int statusCode;
  final String? elderId;
  final String? deviceName;
  final String? token;
  final String? nationalIdMasked;
  final Map<String, dynamic>? profile;
  final Map<String, dynamic>? schedule;
  final bool isBlocked;
  final String blockedReason;
  final String? errorCode;

  bool get isSuccess =>
      statusCode >= 200 &&
      statusCode < 300 &&
      elderId != null &&
      token != null;
}

class ServerPingResponse {
  const ServerPingResponse({required this.serverTimeUtc});

  final DateTime serverTimeUtc;
}

class RemoteAppInfo {
  const RemoteAppInfo({
    required this.maintenanceMode,
    required this.maintenanceMessage,
    required this.minSupportedVersion,
    required this.latestAppVersion,
    required this.serverTimeUtc,
  });

  final bool maintenanceMode;
  final String maintenanceMessage;
  final String minSupportedVersion;
  final String latestAppVersion;
  final DateTime serverTimeUtc;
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

      final decoded = jsonDecode(utf8.decode(response.bodyBytes))
          as Map<String, dynamic>;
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

      final decoded = jsonDecode(utf8.decode(response.bodyBytes))
          as Map<String, dynamic>;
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

  Future<RemotePairingTokenResponse?> createRemotePairingToken({
    required String elderToken,
  }) async {
    if (!isConfigured) return null;

    try {
      final response = await _httpClient
          .post(
            Uri.parse('$_baseUrl/pairing/tokens'),
            headers: <String, String>{
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $elderToken',
            },
          )
          .timeout(ApiConstants.httpTimeout);

      if (response.statusCode < 200 || response.statusCode >= 300) {
        AppLogger.warning(
          _logTag,
          'Remote pairing token generation failed: ${response.statusCode}',
        );
        return null;
      }

      final decoded = jsonDecode(utf8.decode(response.bodyBytes))
          as Map<String, dynamic>;
      return RemotePairingTokenResponse(
        elderId: decoded['elderId'] as String,
        otpCode: decoded['otpCode'] as String,
        qrPayload: decoded['qrPayload'] as String,
        expiresAt: DateTime.parse(decoded['expiresAt'] as String).toUtc(),
      );
    } catch (error, stackTrace) {
      AppLogger.error(
        _logTag,
        'Failed to generate remote pairing token',
        error: error,
        stackTrace: stackTrace,
      );
      return null;
    }
  }

  Future<({RemoteVerifiedCaregiver? session, int statusCode})>
      verifyRemotePairingOtp({
    String? elderId,
    String? elderNationalId,
    String? qrPayload,
    required String otpCode,
    required String caregiverName,
  }) async {
    if (!isConfigured) {
      return (session: null, statusCode: 0);
    }

    try {
      final payload = <String, dynamic>{
        'otpCode': otpCode,
        'caregiverName': caregiverName,
      };
      if (elderId != null && elderId.trim().isNotEmpty) {
        payload['elderId'] = elderId.trim();
      }
      if (elderNationalId != null && elderNationalId.trim().isNotEmpty) {
        payload['elderNationalId'] = elderNationalId.trim();
      }
      if (qrPayload != null && qrPayload.trim().isNotEmpty) {
        payload['qrPayload'] = qrPayload.trim();
      }

      final response = await _httpClient
          .post(
            Uri.parse('$_baseUrl/pairing/verify'),
            headers: const <String, String>{
              'Content-Type': 'application/json',
            },
            body: jsonEncode(payload),
          )
          .timeout(ApiConstants.httpTimeout);

      if (response.statusCode < 200 || response.statusCode >= 300) {
        return (session: null, statusCode: response.statusCode);
      }

      final decoded = jsonDecode(utf8.decode(response.bodyBytes))
          as Map<String, dynamic>;
      return (
        session: RemoteVerifiedCaregiver(
          caregiverId: decoded['caregiverId'] as String,
          elderId: decoded['elderId'] as String,
          caregiverName: decoded['caregiverName'] as String,
          token: decoded['token'] as String,
          elderDeviceName: decoded['elderDeviceName'] as String?,
          elderNationalIdMasked: decoded['elderNationalIdMasked'] as String?,
        ),
        statusCode: response.statusCode,
      );
    } catch (error, stackTrace) {
      AppLogger.error(
        _logTag,
        'Failed to verify remote pairing OTP',
        error: error,
        stackTrace: stackTrace,
      );
      return (session: null, statusCode: 0);
    }
  }

  Future<NationalIdAuthResult> registerWithNationalId({
    required String fullName,
    required String nationalId,
    required String pin,
    String? phone,
    String? deviceName,
    String? existingElderId,
  }) async {
    if (!isConfigured) {
      return const NationalIdAuthResult(statusCode: 0, errorCode: 'OFFLINE');
    }

    try {
      final response = await _httpClient
          .post(
            Uri.parse('$_baseUrl/auth/register-national-id'),
            headers: const <String, String>{
              'Content-Type': 'application/json',
            },
            body: jsonEncode(<String, dynamic>{
              'fullName': fullName.trim(),
              'nationalId': nationalId.trim(),
              'pin': pin.trim(),
              if (phone != null && phone.trim().isNotEmpty)
                'phone': phone.trim(),
              if (deviceName != null && deviceName.trim().isNotEmpty)
                'deviceName': deviceName.trim(),
              if (existingElderId != null && existingElderId.trim().isNotEmpty)
                'existingElderId': existingElderId.trim(),
            }),
          )
          .timeout(ApiConstants.httpTimeout);

      final decoded = response.bodyBytes.isNotEmpty
          ? jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>
          : <String, dynamic>{};

      if (response.statusCode < 200 || response.statusCode >= 300) {
        return NationalIdAuthResult(
          statusCode: response.statusCode,
          errorCode: decoded['error'] as String?,
        );
      }

      return NationalIdAuthResult(
        statusCode: response.statusCode,
        elderId: decoded['elderId'] as String?,
        deviceName: decoded['deviceName'] as String?,
        token: decoded['token'] as String?,
        nationalIdMasked: decoded['nationalIdMasked'] as String?,
        profile: decoded['profile'] as Map<String, dynamic>?,
        schedule: decoded['schedule'] as Map<String, dynamic>?,
        isBlocked: decoded['isBlocked'] == true,
      );
    } catch (error, stackTrace) {
      AppLogger.error(
        _logTag,
        'Failed registering via National ID',
        error: error,
        stackTrace: stackTrace,
      );
      return const NationalIdAuthResult(
        statusCode: 0,
        errorCode: 'NETWORK_ERROR',
      );
    }
  }

  Future<NationalIdAuthResult> loginWithNationalId({
    required String nationalId,
    required String pin,
  }) async {
    if (!isConfigured) {
      return const NationalIdAuthResult(statusCode: 0, errorCode: 'OFFLINE');
    }

    try {
      final response = await _httpClient
          .post(
            Uri.parse('$_baseUrl/auth/login-national-id'),
            headers: const <String, String>{
              'Content-Type': 'application/json',
            },
            body: jsonEncode(<String, dynamic>{
              'nationalId': nationalId.trim(),
              'pin': pin.trim(),
            }),
          )
          .timeout(ApiConstants.httpTimeout);

      final decoded = response.bodyBytes.isNotEmpty
          ? jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>
          : <String, dynamic>{};

      if (response.statusCode == 403 &&
          decoded['error'] == 'ACCOUNT_BLOCKED') {
        return NationalIdAuthResult(
          statusCode: 403,
          isBlocked: true,
          blockedReason: (decoded['message'] as String? ?? '').trim(),
          errorCode: 'ACCOUNT_BLOCKED',
        );
      }

      if (response.statusCode < 200 || response.statusCode >= 300) {
        return NationalIdAuthResult(
          statusCode: response.statusCode,
          errorCode: decoded['error'] as String?,
        );
      }

      return NationalIdAuthResult(
        statusCode: response.statusCode,
        elderId: decoded['elderId'] as String?,
        deviceName: decoded['deviceName'] as String?,
        token: decoded['token'] as String?,
        nationalIdMasked: decoded['nationalIdMasked'] as String?,
        profile: decoded['profile'] as Map<String, dynamic>?,
        schedule: decoded['schedule'] as Map<String, dynamic>?,
        isBlocked: decoded['isBlocked'] == true,
      );
    } catch (error, stackTrace) {
      AppLogger.error(
        _logTag,
        'Failed logging in via National ID',
        error: error,
        stackTrace: stackTrace,
      );
      return const NationalIdAuthResult(
        statusCode: 0,
        errorCode: 'NETWORK_ERROR',
      );
    }
  }

  Future<Map<String, dynamic>?> fetchRemoteCaregiverDashboard({
    required String elderId,
    required String caregiverToken,
  }) async {
    if (!isConfigured) return null;

    try {
      final response = await _httpClient
          .get(
            Uri.parse('$_baseUrl/elders/$elderId/dashboard'),
            headers: <String, String>{
              'Authorization': 'Bearer $caregiverToken',
            },
          )
          .timeout(ApiConstants.httpTimeout);

      if (response.statusCode < 200 || response.statusCode >= 300) {
        return null;
      }
      return jsonDecode(utf8.decode(response.bodyBytes))
          as Map<String, dynamic>;
    } catch (error, stackTrace) {
      AppLogger.error(
        _logTag,
        'Failed fetching remote caregiver dashboard',
        error: error,
        stackTrace: stackTrace,
      );
      return null;
    }
  }

  Future<Map<String, dynamic>?> fetchRemoteElderSchedule({
    required String elderId,
    required String elderToken,
  }) async {
    if (!isConfigured) return null;

    try {
      final response = await _httpClient
          .get(
            Uri.parse('$_baseUrl/elders/$elderId/schedule'),
            headers: <String, String>{
              'Authorization': 'Bearer $elderToken',
            },
          )
          .timeout(ApiConstants.httpTimeout);

      if (response.statusCode < 200 || response.statusCode >= 300) {
        return null;
      }
      return jsonDecode(utf8.decode(response.bodyBytes))
          as Map<String, dynamic>;
    } catch (error, stackTrace) {
      AppLogger.error(
        _logTag,
        'Failed pulling remote elder schedule',
        error: error,
        stackTrace: stackTrace,
      );
      return null;
    }
  }

  Future<List<Map<String, dynamic>>> fetchRemotePairingStatus({
    required String authToken,
  }) async {
    if (!isConfigured) return const <Map<String, dynamic>>[];

    try {
      final response = await _httpClient
          .get(
            Uri.parse('$_baseUrl/pairing/status'),
            headers: <String, String>{
              'Authorization': 'Bearer $authToken',
            },
          )
          .timeout(ApiConstants.httpTimeout);

      if (response.statusCode < 200 || response.statusCode >= 300) {
        return const <Map<String, dynamic>>[];
      }
      final decoded = jsonDecode(utf8.decode(response.bodyBytes))
          as Map<String, dynamic>;
      final raw =
          decoded['caregivers'] as List<dynamic>? ?? const <dynamic>[];
      return raw.whereType<Map<String, dynamic>>().toList(growable: false);
    } catch (error, stackTrace) {
      AppLogger.error(
        _logTag,
        'Failed fetching remote pairing status',
        error: error,
        stackTrace: stackTrace,
      );
      return const <Map<String, dynamic>>[];
    }
  }

  Future<bool> syncRemoteSchedule({
    required String elderId,
    required String caregiverToken,
    required AlarmScheduleConfigModel schedule,
  }) async {
    if (!isConfigured) return false;

    try {
      final response = await _httpClient
          .put(
            Uri.parse('$_baseUrl/elders/$elderId/schedule'),
            headers: <String, String>{
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $caregiverToken',
            },
            body: jsonEncode(<String, dynamic>{
              'hour': schedule.hour,
              'minute': schedule.minute,
              'slots': schedule.slots
                  .map((s) => <String, int>{'hour': s.hour, 'minute': s.minute})
                  .toList(growable: false),
              'timezoneOffsetMinutes': DateTime.now().timeZoneOffset.inMinutes,
              'isEnabled': schedule.isEnabled,
              'stage1Minutes': schedule.stage1Minutes,
              'stage2Minutes': schedule.stage2Minutes,
              'stage3Minutes': schedule.stage3Minutes,
              'reminderStyle': schedule.reminderStyle.wireValue,
              'stage2AfterMinutes': schedule.stage2AfterMinutes,
            }),
          )
          .timeout(ApiConstants.httpTimeout);

      return response.statusCode >= 200 && response.statusCode < 300;
    } catch (error, stackTrace) {
      AppLogger.error(
        _logTag,
        'Failed to sync schedule with backend',
        error: error,
        stackTrace: stackTrace,
      );
      return false;
    }
  }

  Future<bool> syncRemoteLocationConsent({
    required String elderId,
    required String caregiverToken,
    required bool enabled,
  }) async {
    if (!isConfigured) return false;

    try {
      final response = await _httpClient
          .put(
            Uri.parse('$_baseUrl/elders/$elderId/privacy/location-consent'),
            headers: <String, String>{
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $caregiverToken',
            },
            body: jsonEncode(<String, dynamic>{'enabled': enabled}),
          )
          .timeout(ApiConstants.httpTimeout);

      return response.statusCode >= 200 && response.statusCode < 300;
    } catch (error, stackTrace) {
      AppLogger.error(
        _logTag,
        'Failed to sync location consent with backend',
        error: error,
        stackTrace: stackTrace,
      );
      return false;
    }
  }

  Future<bool> addRemoteEmergencyContact({
    required String elderId,
    required String caregiverToken,
    required EmergencyContactModel contact,
  }) async {
    if (!isConfigured) return false;

    try {
      final response = await _httpClient
          .post(
            Uri.parse('$_baseUrl/elders/$elderId/emergency-contacts'),
            headers: <String, String>{
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $caregiverToken',
            },
            body: jsonEncode(<String, dynamic>{
              'clientContactId': contact.id,
              'name': contact.name,
              'relationship': contact.relationship,
              'phone': contact.e164Phone,
              'telegramUsername': ?contact.telegramUsername,
              'personalMessage': ?contact.personalMessage,
            }),
          )
          .timeout(ApiConstants.httpTimeout);

      return response.statusCode >= 200 && response.statusCode < 300;
    } catch (error, stackTrace) {
      AppLogger.error(
        _logTag,
        'Failed to sync emergency contact to backend',
        error: error,
        stackTrace: stackTrace,
      );
      return false;
    }
  }

  Future<bool> deleteRemoteEmergencyContact({
    required String elderId,
    required String caregiverToken,
    required String contactId,
  }) async {
    if (!isConfigured) return false;

    try {
      final response = await _httpClient
          .delete(
            Uri.parse(
              '$_baseUrl/elders/$elderId/emergency-contacts/$contactId',
            ),
            headers: <String, String>{
              'Authorization': 'Bearer $caregiverToken',
            },
          )
          .timeout(ApiConstants.httpTimeout);

      return response.statusCode >= 200 && response.statusCode < 300;
    } catch (error, stackTrace) {
      AppLogger.error(
        _logTag,
        'Failed to delete remote emergency contact',
        error: error,
        stackTrace: stackTrace,
      );
      return false;
    }
  }

  Future<bool> registerCaregiverFcmToken({
    required String elderId,
    required String caregiverToken,
    required String fcmToken,
  }) async {
    if (!isConfigured || fcmToken.trim().isEmpty) return false;

    try {
      final response = await _httpClient
          .put(
            Uri.parse('$_baseUrl/elders/$elderId/caregivers/fcm-token'),
            headers: <String, String>{
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $caregiverToken',
            },
            body: jsonEncode(<String, dynamic>{'fcmToken': fcmToken.trim()}),
          )
          .timeout(ApiConstants.httpTimeout);

      return response.statusCode >= 200 && response.statusCode < 300;
    } catch (error, stackTrace) {
      AppLogger.error(
        _logTag,
        'Failed to register caregiver FCM token',
        error: error,
        stackTrace: stackTrace,
      );
      return false;
    }
  }

  Future<ServerPingResponse?> fetchServerPing() async {
    if (!isConfigured) return null;

    try {
      final response = await _httpClient
          .get(Uri.parse('$_baseUrl/ping'))
          .timeout(ApiConstants.httpTimeout);

      if (response.statusCode < 200 || response.statusCode >= 300) {
        return null;
      }

      final decoded = jsonDecode(utf8.decode(response.bodyBytes))
          as Map<String, dynamic>;
      final rawTime = decoded['serverTimeUtc'] as String?;
      if (rawTime == null || rawTime.isEmpty) {
        return null;
      }
      return ServerPingResponse(
        serverTimeUtc: DateTime.parse(rawTime).toUtc(),
      );
    } catch (error, stackTrace) {
      AppLogger.error(
        _logTag,
        'Failed to fetch server ping for clock drift check',
        error: error,
        stackTrace: stackTrace,
      );
      return null;
    }
  }

  Future<RemoteAppInfo?> fetchAppInfo() async {
    if (!isConfigured) return null;

    try {
      final response = await _httpClient
          .get(Uri.parse('$_baseUrl/app-info'))
          .timeout(ApiConstants.httpTimeout);

      if (response.statusCode < 200 || response.statusCode >= 300) {
        return null;
      }

      final decoded = jsonDecode(utf8.decode(response.bodyBytes))
          as Map<String, dynamic>;
      final rawTime = decoded['serverTimeUtc'] as String?;
      return RemoteAppInfo(
        maintenanceMode: decoded['maintenanceMode'] == true,
        maintenanceMessage:
            (decoded['maintenanceMessage'] as String? ?? '').trim(),
        minSupportedVersion:
            (decoded['minSupportedVersion'] as String? ?? '1.0.0').trim(),
        latestAppVersion:
            (decoded['latestAppVersion'] as String? ?? '1.0.0').trim(),
        serverTimeUtc: rawTime != null
            ? DateTime.parse(rawTime).toUtc()
            : DateTime.now().toUtc(),
      );
    } catch (error, stackTrace) {
      AppLogger.error(
        _logTag,
        'Failed to fetch remote app info',
        error: error,
        stackTrace: stackTrace,
      );
      return null;
    }
  }

  Future<bool> syncRemoteBiometricLock({
    required String elderId,
    required String caregiverToken,
    required bool enabled,
  }) async {
    if (!isConfigured) return false;

    try {
      final response = await _httpClient
          .put(
            Uri.parse('$_baseUrl/elders/$elderId/security/biometric'),
            headers: <String, String>{
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $caregiverToken',
            },
            body: jsonEncode(<String, dynamic>{'enabled': enabled}),
          )
          .timeout(ApiConstants.httpTimeout);

      return response.statusCode >= 200 && response.statusCode < 300;
    } catch (error, stackTrace) {
      AppLogger.error(
        _logTag,
        'Failed to sync biometric lock setting with backend',
        error: error,
        stackTrace: stackTrace,
      );
      return false;
    }
  }

  Future<({Map<String, dynamic>? body, int statusCode})> triggerInstantSos({
    required String elderId,
    required String elderToken,
    required String idempotencyKey,
    String source = 'app',
    double? latitude,
    double? longitude,
    bool? broadcastToNearby,
    bool? sharePhoneWithNearby,
  }) async {
    if (!isConfigured) return (body: null, statusCode: 0);

    try {
      final response = await _httpClient
          .post(
            Uri.parse('$_baseUrl/elders/$elderId/sos'),
            headers: <String, String>{
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $elderToken',
              'Idempotency-Key': idempotencyKey,
            },
            body: jsonEncode(<String, dynamic>{
              'source': source,
              'idempotencyKey': idempotencyKey,
              if (latitude != null && longitude != null)
                'location': <String, double>{
                  'latitude': latitude,
                  'longitude': longitude,
                },
              'broadcastToNearby': ?broadcastToNearby,
              'sharePhoneWithNearby': ?sharePhoneWithNearby,
            }),
          )
          .timeout(ApiConstants.httpTimeout);

      final decoded = response.bodyBytes.isNotEmpty
          ? jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>
          : null;
      return (body: decoded, statusCode: response.statusCode);
    } catch (error, stackTrace) {
      AppLogger.error(
        _logTag,
        'Failed to trigger remote SOS',
        error: error,
        stackTrace: stackTrace,
      );
      return (body: null, statusCode: 0);
    }
  }

  Future<bool> resolveActiveSos({
    required String elderId,
    required String elderToken,
    required String sosId,
  }) async {
    if (!isConfigured) return false;

    try {
      final response = await _httpClient
          .post(
            Uri.parse('$_baseUrl/elders/$elderId/sos/$sosId/resolve'),
            headers: <String, String>{
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $elderToken',
            },
          )
          .timeout(ApiConstants.httpTimeout);
      return response.statusCode >= 200 && response.statusCode < 300;
    } catch (error, stackTrace) {
      AppLogger.error(
        _logTag,
        'Failed to resolve active SOS',
        error: error,
        stackTrace: stackTrace,
      );
      return false;
    }
  }

  Future<bool> updateSosBroadcastSettings({
    required String elderId,
    required String authToken,
    required bool broadcastToNearby,
    required bool sharePhoneWithNearby,
  }) async {
    if (!isConfigured) return false;

    try {
      final response = await _httpClient
          .put(
            Uri.parse('$_baseUrl/elders/$elderId/sos/broadcast'),
            headers: <String, String>{
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $authToken',
            },
            body: jsonEncode(<String, dynamic>{
              'broadcastToNearby': broadcastToNearby,
              'sharePhoneWithNearby': sharePhoneWithNearby,
            }),
          )
          .timeout(ApiConstants.httpTimeout);
      return response.statusCode >= 200 && response.statusCode < 300;
    } catch (error, stackTrace) {
      AppLogger.error(
        _logTag,
        'Failed to update SOS broadcast settings',
        error: error,
        stackTrace: stackTrace,
      );
      return false;
    }
  }

  Future<List<Map<String, dynamic>>> fetchNearbySosAlerts({
    required String authToken,
    required double latitude,
    required double longitude,
    double radiusKm = 5,
  }) async {
    if (!isConfigured) return const <Map<String, dynamic>>[];

    try {
      final uri = Uri.parse('$_baseUrl/sos/nearby').replace(
        queryParameters: <String, String>{
          'lat': latitude.toString(),
          'lng': longitude.toString(),
          'radiusKm': radiusKm.toString(),
        },
      );
      final response = await _httpClient
          .get(
            uri,
            headers: <String, String>{'Authorization': 'Bearer $authToken'},
          )
          .timeout(ApiConstants.httpTimeout);

      if (response.statusCode < 200 || response.statusCode >= 300) {
        return const <Map<String, dynamic>>[];
      }
      final decoded = jsonDecode(utf8.decode(response.bodyBytes))
          as Map<String, dynamic>;
      final raw = decoded['alerts'] as List<dynamic>? ?? const <dynamic>[];
      return raw.whereType<Map<String, dynamic>>().toList(growable: false);
    } catch (error, stackTrace) {
      AppLogger.error(
        _logTag,
        'Failed to fetch nearby SOS alerts',
        error: error,
        stackTrace: stackTrace,
      );
      return const <Map<String, dynamic>>[];
    }
  }

  Future<bool> reportNearbySosAbuse({
    required String authToken,
    required String sosId,
    required String reason,
  }) async {
    if (!isConfigured) return false;

    try {
      final response = await _httpClient
          .post(
            Uri.parse('$_baseUrl/sos/alerts/$sosId/report'),
            headers: <String, String>{
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $authToken',
            },
            body: jsonEncode(<String, dynamic>{'reason': reason}),
          )
          .timeout(ApiConstants.httpTimeout);
      return response.statusCode >= 200 && response.statusCode < 300;
    } catch (error, stackTrace) {
      AppLogger.error(
        _logTag,
        'Failed to report nearby SOS abuse',
        error: error,
        stackTrace: stackTrace,
      );
      return false;
    }
  }

  Future<Map<String, dynamic>?> fetchDailyDeed() async {
    if (!isConfigured) return null;

    try {
      final response = await _httpClient
          .get(Uri.parse('$_baseUrl/daily-deeds/random'))
          .timeout(ApiConstants.httpTimeout);
      if (response.statusCode < 200 || response.statusCode >= 300) return null;
      final decoded = jsonDecode(utf8.decode(response.bodyBytes))
          as Map<String, dynamic>;
      return decoded['deed'] as Map<String, dynamic>?;
    } catch (error, stackTrace) {
      AppLogger.error(
        _logTag,
        'Failed to fetch daily deed',
        error: error,
        stackTrace: stackTrace,
      );
      return null;
    }
  }

  Future<({List<Map<String, dynamic>> items, int unreadCount})>
      fetchNotifications({
    required String elderId,
    required String authToken,
  }) async {
    if (!isConfigured) {
      return (items: const <Map<String, dynamic>>[], unreadCount: 0);
    }

    try {
      final response = await _httpClient
          .get(
            Uri.parse('$_baseUrl/elders/$elderId/notifications'),
            headers: <String, String>{'Authorization': 'Bearer $authToken'},
          )
          .timeout(ApiConstants.httpTimeout);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        return (items: const <Map<String, dynamic>>[], unreadCount: 0);
      }
      final decoded = jsonDecode(utf8.decode(response.bodyBytes))
          as Map<String, dynamic>;
      final raw =
          decoded['notifications'] as List<dynamic>? ?? const <dynamic>[];
      return (
        items: raw.whereType<Map<String, dynamic>>().toList(growable: false),
        unreadCount: (decoded['unreadCount'] as num?)?.toInt() ?? 0,
      );
    } catch (error, stackTrace) {
      AppLogger.error(
        _logTag,
        'Failed to fetch notifications',
        error: error,
        stackTrace: stackTrace,
      );
      return (items: const <Map<String, dynamic>>[], unreadCount: 0);
    }
  }

  Future<bool> markNotificationsRead({
    required String elderId,
    required String authToken,
  }) async {
    if (!isConfigured) return false;
    try {
      final response = await _httpClient
          .post(
            Uri.parse('$_baseUrl/elders/$elderId/notifications/mark-read'),
            headers: <String, String>{'Authorization': 'Bearer $authToken'},
          )
          .timeout(ApiConstants.httpTimeout);
      return response.statusCode >= 200 && response.statusCode < 300;
    } catch (_) {
      return false;
    }
  }

  Future<Map<String, dynamic>?> fetchRealtimeStatus({
    required String elderId,
    required String authToken,
  }) async {
    if (!isConfigured) return null;
    try {
      final response = await _httpClient
          .get(
            Uri.parse('$_baseUrl/elders/$elderId/realtime-status'),
            headers: <String, String>{'Authorization': 'Bearer $authToken'},
          )
          .timeout(ApiConstants.httpTimeout);
      if (response.statusCode < 200 || response.statusCode >= 300) return null;
      return jsonDecode(utf8.decode(response.bodyBytes))
          as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  Future<Map<String, dynamic>?> updateRemoteProfile({
    required String elderId,
    required String authToken,
    required String deviceName,
    required String fullName,
    int? age,
    String gender = '',
    String? phone,
  }) async {
    if (!isConfigured) return null;
    try {
      final response = await _httpClient
          .put(
            Uri.parse('$_baseUrl/elders/$elderId/profile'),
            headers: <String, String>{
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $authToken',
            },
            body: jsonEncode(<String, dynamic>{
              'deviceName': deviceName,
              'fullName': fullName,
              'age': age,
              'gender': gender,
              'phone': phone,
            }),
          )
          .timeout(ApiConstants.httpTimeout);
      if (response.statusCode < 200 || response.statusCode >= 300) return null;
      return jsonDecode(utf8.decode(response.bodyBytes))
          as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  Future<bool> logoutRemoteSession({required String authToken}) async {
    if (!isConfigured) return false;
    try {
      final response = await _httpClient
          .post(
            Uri.parse('$_baseUrl/auth/logout'),
            headers: <String, String>{'Authorization': 'Bearer $authToken'},
          )
          .timeout(ApiConstants.httpTimeout);
      return response.statusCode >= 200 && response.statusCode < 300;
    } catch (_) {
      return false;
    }
  }

  Future<bool> deleteRemoteAccount({required String authToken}) async {
    if (!isConfigured) return false;
    try {
      final response = await _httpClient
          .delete(
            Uri.parse('$_baseUrl/auth/account'),
            headers: <String, String>{'Authorization': 'Bearer $authToken'},
          )
          .timeout(ApiConstants.httpTimeout);
      return response.statusCode >= 200 && response.statusCode < 300;
    } catch (_) {
      return false;
    }
  }

  Future<List<Map<String, dynamic>>> fetchSupportTickets({
    required String elderId,
    required String authToken,
  }) async {
    if (!isConfigured) return const <Map<String, dynamic>>[];
    try {
      final response = await _httpClient
          .get(
            Uri.parse('$_baseUrl/elders/$elderId/support/tickets'),
            headers: <String, String>{'Authorization': 'Bearer $authToken'},
          )
          .timeout(ApiConstants.httpTimeout);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        return const <Map<String, dynamic>>[];
      }
      final decoded = jsonDecode(utf8.decode(response.bodyBytes))
          as Map<String, dynamic>;
      final raw = decoded['tickets'] as List<dynamic>? ?? const <dynamic>[];
      return raw.whereType<Map<String, dynamic>>().toList(growable: false);
    } catch (_) {
      return const <Map<String, dynamic>>[];
    }
  }

  Future<({Map<String, dynamic>? ticket, int statusCode})> createSupportTicket({
    required String elderId,
    required String authToken,
    required String typeCode,
    required String subject,
    required String message,
  }) async {
    if (!isConfigured) return (ticket: null, statusCode: 0);
    try {
      final response = await _httpClient
          .post(
            Uri.parse('$_baseUrl/elders/$elderId/support/tickets'),
            headers: <String, String>{
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $authToken',
            },
            body: jsonEncode(<String, dynamic>{
              'typeCode': typeCode,
              'subject': subject,
              'message': message,
            }),
          )
          .timeout(ApiConstants.httpTimeout);
      final decoded = response.bodyBytes.isNotEmpty
          ? jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>
          : null;
      return (
        ticket: decoded?['ticket'] as Map<String, dynamic>?,
        statusCode: response.statusCode,
      );
    } catch (_) {
      return (ticket: null, statusCode: 0);
    }
  }

  Future<Map<String, dynamic>?> replySupportTicket({
    required String elderId,
    required String authToken,
    required String ticketId,
    required String message,
  }) async {
    if (!isConfigured) return null;
    try {
      final response = await _httpClient
          .post(
            Uri.parse(
              '$_baseUrl/elders/$elderId/support/tickets/$ticketId/messages',
            ),
            headers: <String, String>{
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $authToken',
            },
            body: jsonEncode(<String, dynamic>{'message': message}),
          )
          .timeout(ApiConstants.httpTimeout);
      if (response.statusCode < 200 || response.statusCode >= 300) return null;
      final decoded = jsonDecode(utf8.decode(response.bodyBytes))
          as Map<String, dynamic>;
      return decoded['ticket'] as Map<String, dynamic>?;
    } catch (_) {
      return null;
    }
  }

  Future<Map<String, dynamic>?> fetchDonationCatalog() async {
    if (!isConfigured) return null;
    try {
      final response = await _httpClient
          .get(Uri.parse('$_baseUrl/packages/donations'))
          .timeout(ApiConstants.httpTimeout);
      if (response.statusCode < 200 || response.statusCode >= 300) return null;
      return jsonDecode(utf8.decode(response.bodyBytes))
          as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  Future<({Map<String, dynamic>? receipt, int statusCode})>
      submitManualDonation({
    required String elderId,
    required String authToken,
    required String packageId,
    required String paymentMethod,
    required String referenceCode,
    String note = '',
    required String idempotencyKey,
  }) async {
    if (!isConfigured) return (receipt: null, statusCode: 0);
    try {
      final response = await _httpClient
          .post(
            Uri.parse('$_baseUrl/elders/$elderId/donations/manual'),
            headers: <String, String>{
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $authToken',
              'Idempotency-Key': idempotencyKey,
            },
            body: jsonEncode(<String, dynamic>{
              'packageId': packageId,
              'paymentMethod': paymentMethod,
              'referenceCode': referenceCode,
              'note': note,
            }),
          )
          .timeout(ApiConstants.httpTimeout);
      final decoded = response.bodyBytes.isNotEmpty
          ? jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>
          : null;
      return (
        receipt: decoded?['receipt'] as Map<String, dynamic>?,
        statusCode: response.statusCode,
      );
    } catch (_) {
      return (receipt: null, statusCode: 0);
    }
  }
}
