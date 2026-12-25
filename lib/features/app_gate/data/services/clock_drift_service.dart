import 'package:tameni/core/constants/api_constants.dart';
import 'package:tameni/core/network/tameni_api_client.dart';
import 'package:tameni/core/utils/app_logger.dart';
import 'package:tameni/features/app_gate/domain/entities/clock_drift_status.dart';

/// Compares local device clock against backend UTC ping without blocking offline use.
class ClockDriftService {
  const ClockDriftService({
    required TameniApiClient apiClient,
    required DateTime Function() nowProvider,
    Duration maxAllowedDrift = ApiConstants.maxAllowedClockDrift,
  })  : _apiClient = apiClient,
        _nowProvider = nowProvider,
        _maxAllowedDrift = maxAllowedDrift;

  static const String _logTag = 'ClockDriftService';
  final TameniApiClient _apiClient;
  final DateTime Function() _nowProvider;
  final Duration _maxAllowedDrift;

  Future<ClockDriftStatus> checkClockDrift() async {
    if (!_apiClient.isConfigured) {
      return const ClockDriftStatus.unchecked();
    }

    try {
      final ping = await _apiClient.fetchServerPing();
      if (ping == null) {
        return const ClockDriftStatus.unchecked();
      }

      final localUtc = _nowProvider().toUtc();
      final drift = localUtc.difference(ping.serverTimeUtc).abs();
      return ClockDriftStatus(
        isChecked: true,
        hasDrift: drift > _maxAllowedDrift,
        drift: drift,
        serverTimeUtc: ping.serverTimeUtc,
      );
    } catch (error, stackTrace) {
      AppLogger.error(
        _logTag,
        'Clock drift check failed safely (continuing offline)',
        error: error,
        stackTrace: stackTrace,
      );
      return const ClockDriftStatus.unchecked();
    }
  }
}
