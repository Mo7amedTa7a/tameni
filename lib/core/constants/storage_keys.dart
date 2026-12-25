/// Centralized keys for encrypted local storage (`flutter_secure_storage`).
abstract final class StorageKeys {
  /// Serialized JSON of the active [CheckInCycle] state machine snapshot.
  static const String activeCheckInCycle = 'tameni.alarm.active_check_in_cycle';

  /// Serialized JSON list of completed or escalated cycles awaiting server sync.
  static const String pendingSyncCycles = 'tameni.alarm.pending_sync_cycles';

  /// Serialized JSON of the active daily [AlarmScheduleConfig].
  static const String alarmScheduleConfig = 'tameni.alarm.schedule_config';

  /// Serialized JSON of the latest [DeviceHeartbeat] (battery + network status).
  static const String latestDeviceHeartbeat = 'tameni.alarm.latest_heartbeat';

  /// Serialized JSON list of completed daily check-in history logs.
  static const String checkInHistoryLogs = 'tameni.caregiver.check_in_history';

  /// Serialized JSON list of security audit logs (schedule & contact changes).
  static const String securityAuditLogs = 'tameni.security.audit_logs';

  /// Serialized JSON of the short-lived single-use [PairingToken].
  static const String activePairingToken = 'tameni.security.active_pairing_token';

  /// Persisted active experience mode (`elder` or `caregiver`).
  static const String activeAppMode = 'tameni.app.active_mode';

  /// Explicit user consent flag for conditional emergency location sharing.
  static const String locationConsentEnabled =
      'tameni.privacy.location_consent_enabled';

  /// ISO-8601 UTC timestamp of the last emergency alert trigger for rate limiting.
  static const String lastEmergencyAlertAt =
      'tameni.security.last_emergency_alert_at';

  /// JWT or session token for authenticated API calls.
  static const String authToken = 'tameni.security.auth_token';

  /// Encrypted caregiver-elder pairing metadata.
  static const String pairingSession = 'tameni.security.pairing_session';

  /// Registered backend identifier for this elder device.
  static const String elderDeviceId = 'tameni.security.elder_device_id';

  /// Backend elderId of the senior monitored by this phone in Caregiver Mode.
  static const String pairedElderId = 'tameni.security.paired_elder_id';

  /// Display name of the senior monitored by this phone in Caregiver Mode.
  static const String pairedElderName = 'tameni.security.paired_elder_name';

  /// Masked Egyptian National ID of the monitored senior (if registered with NID).
  static const String pairedElderNationalIdMasked =
      'tameni.security.paired_elder_national_id_masked';

  /// Masked Egyptian National ID for this account (`**********1234`, never full ID).
  static const String nationalIdMasked = 'tameni.security.national_id_masked';

  /// Stored block reason if the backend suspended this account.
  static const String accountBlockedReason =
      'tameni.security.account_blocked_reason';

  /// JWT token issued to a verified paired caregiver session.
  static const String caregiverAuthToken = 'tameni.security.caregiver_auth_token';

  /// Last Firebase Cloud Messaging token registered with the backend.
  static const String registeredFcmToken = 'tameni.security.registered_fcm_token';

  /// Encrypted list of verified E.164 emergency contacts.
  static const String emergencyContacts = 'tameni.security.emergency_contacts';

  /// Optional biometric lock flag protecting Caregiver Mode settings.
  static const String biometricLockEnabled =
      'tameni.security.biometric_lock_enabled';

  /// Persisted active SOS state snapshot (1-hour active window).
  static const String activeSosAlert = 'tameni.sos.active_alert';

  /// Persisted UTC timestamps of SOS triggers in the last 24h for daily quota.
  static const String sosDailyTimestamps = 'tameni.sos.daily_timestamps';

  /// Opt-in flag for broadcasting active SOS to nearby Tameni users.
  static const String sosBroadcastEnabled = 'tameni.sos.broadcast_enabled';

  /// Separate opt-in flag for sharing phone number with nearby SOS responders.
  static const String sosSharePhoneEnabled = 'tameni.sos.share_phone_enabled';

  /// Whether the interactive onboarding guide has been viewed/completed.
  static const String onboardingCompleted = 'tameni.app.onboarding_completed';

  /// Persisted app locale code (`ar`, `en`, `fr`, `tr`, `es`, `it`).
  static const String preferredLocaleCode = 'tameni.app.preferred_locale';

  /// Encrypted user profile snapshot (`deviceName`, `fullName`, `age`, `gender`, `phone`).
  static const String userProfileSnapshot = 'tameni.profile.snapshot';

  /// Whether persistent lock-screen SOS notification is enabled on Android.
  static const String sosLockNotificationEnabled =
      'tameni.sos.lock_notification_enabled';
}
