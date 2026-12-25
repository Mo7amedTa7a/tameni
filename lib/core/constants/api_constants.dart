/// Centralized HTTP/TLS and optional Firebase configuration.
abstract final class ApiConstants {
  /// Optional compile-time backend URL (`--dart-define=TAMENI_API_URL=https://...`).
  static const String defaultApiBaseUrl = String.fromEnvironment(
    'TAMENI_API_URL',
    defaultValue: 'https://tameni-theta.vercel.app/api/v1',
  );

  /// Whether loopback HTTP (`localhost`/`127.0.0.1`/`10.0.2.2`) is permitted for local dev.
  static const bool allowLoopbackHttpForDev = bool.fromEnvironment(
    'TAMENI_ALLOW_DEV_LOOPBACK_HTTP',
    defaultValue: false,
  );

  /// Network timeout for sync and heartbeat requests.
  static const Duration httpTimeout = Duration(seconds: 10);

  /// Current semantic app version compared against server `minSupportedVersion`.
  static const String appVersion = '1.0.0';

  /// Maximum acceptable local-clock drift before displaying a warning.
  static const Duration maxAllowedClockDrift = Duration(minutes: 2);

  /// Optional Firebase options supplied via `--dart-define` (especially for Web).
  static const String firebaseApiKey = String.fromEnvironment(
    'TAMENI_FIREBASE_API_KEY',
    defaultValue: '',
  );
  static const String firebaseAppId = String.fromEnvironment(
    'TAMENI_FIREBASE_APP_ID',
    defaultValue: '',
  );
  static const String firebaseMessagingSenderId = String.fromEnvironment(
    'TAMENI_FIREBASE_SENDER_ID',
    defaultValue: '',
  );
  static const String firebaseProjectId = String.fromEnvironment(
    'TAMENI_FIREBASE_PROJECT_ID',
    defaultValue: '',
  );
  static const String firebaseWebVapidKey = String.fromEnvironment(
    'TAMENI_FIREBASE_VAPID_KEY',
    defaultValue: '',
  );

  static bool get hasDartDefineFirebaseOptions =>
      firebaseApiKey.isNotEmpty &&
      firebaseAppId.isNotEmpty &&
      firebaseMessagingSenderId.isNotEmpty &&
      firebaseProjectId.isNotEmpty;
}
