/// Centralized HTTP/TLS configuration for the Node.js Express backend.
abstract final class ApiConstants {
  /// Optional compile-time backend URL (`--dart-define=TAMENI_API_URL=https://...`).
  static const String defaultApiBaseUrl = String.fromEnvironment(
    'TAMENI_API_URL',
    defaultValue: '',
  );

  /// Whether loopback HTTP (`localhost`/`127.0.0.1`/`10.0.2.2`) is permitted for local dev.
  static const bool allowLoopbackHttpForDev = bool.fromEnvironment(
    'TAMENI_ALLOW_DEV_LOOPBACK_HTTP',
    defaultValue: false,
  );

  /// Network timeout for sync and heartbeat requests.
  static const Duration httpTimeout = Duration(seconds: 10);
}
