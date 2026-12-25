// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Tameni';

  @override
  String get foundationReadyTitle => 'Tameni Foundation Ready';

  @override
  String get foundationReadySubtitle =>
      'Theme tokens, escalation state machine, and encrypted storage are configured.';

  @override
  String get statusIdle => 'Waiting for daily check-in time';

  @override
  String get statusStage1Gentle => 'Time for your daily check-in';

  @override
  String get statusStage2Reminder => 'Follow-up check-in reminder';

  @override
  String get statusStage3Urgent => 'Urgent alert: please confirm you are safe';

  @override
  String get statusEscalatedEmergency => 'Paired caregivers have been alerted';

  @override
  String get statusAcknowledged => 'Checked in safely today';

  @override
  String get elderFamilyButton => 'Family';

  @override
  String elderNextAlarmTime(String time) {
    return 'Next daily check-in: $time';
  }

  @override
  String get elderIdleDescription =>
      'Everything is calm right now. You can confirm early anytime.';

  @override
  String get elderAcknowledgedDescription =>
      'You are all set for today. Your confirmation is saved and will sync automatically.';

  @override
  String get elderConfirmNowPrimaryButton => 'I Am Safe — Confirm Check-In';

  @override
  String get elderConfirmedReassuranceButton => 'Confirmed Today';

  @override
  String get elderCheckInConfirmedSnackbar => 'Your daily check-in was saved';

  @override
  String get elderPermissionWarningTitle => 'Alarm permissions incomplete';

  @override
  String get elderPermissionWarningBody =>
      'Enable required permissions so alarms ring reliably even while the phone sleeps.';

  @override
  String get elderOpenPermissionsButton => 'Review Alarm Permissions';

  @override
  String elderPairedWithLabel(String name) {
    return 'Paired with: $name';
  }

  @override
  String get elderNotPairedLabel => 'Not paired with a caregiver yet';

  @override
  String get wakeStage1Subtitle =>
      'Good day! Tap the button below to let your family know you are safe.';

  @override
  String get wakeStage2Subtitle =>
      'The first reminder passed. Tap below to stop the alarm and reassure your family.';

  @override
  String get wakeStage3Subtitle =>
      'Urgent alert before notifying family! Tap the green button immediately to confirm.';

  @override
  String get wakeEmergencySubtitle =>
      'Emergency alert sent to paired caregivers. If you are safe, tap below immediately.';

  @override
  String get wakeOfflineBadge => 'Works 100% offline';

  @override
  String get permissionsScreenTitle => 'Reliable Alarm Permissions';

  @override
  String get permissionsScreenSubtitle =>
      'These settings keep alarms working accurately during screen lock and Doze mode.';

  @override
  String get permissionNotificationsTitle =>
      'Alarm & Full-Screen Notifications';

  @override
  String get permissionNotificationsDesc =>
      'Displays the high-contrast check-in screen immediately at alarm time.';

  @override
  String get permissionExactAlarmTitle => 'Exact Alarm Scheduling';

  @override
  String get permissionExactAlarmDesc =>
      'Triggers escalation stages on the exact minute without OS delay.';

  @override
  String get permissionBatteryTitle => 'Battery Optimization Exemption';

  @override
  String get permissionBatteryDesc =>
      'Prevents the OS from pausing alarms in deep Doze sleep.';

  @override
  String get permissionGrantedBadge => 'Enabled';

  @override
  String get permissionEnableButton => 'Enable Now';

  @override
  String get commonBack => 'Back';

  @override
  String get pairingScreenTitle => 'Family Pairing & Mode Switch';

  @override
  String get pairingElderCardTitle => 'Elder Device Pairing Code';

  @override
  String get pairingSingleUseNotice =>
      'Single-use only and expires in 10 minutes.';

  @override
  String get pairingOtpLabel => 'Verification Code';

  @override
  String pairingExpiresAt(String time) {
    return 'Expires at: $time';
  }

  @override
  String get pairingGenerateCodeButton => 'Generate New Pairing Code';

  @override
  String get pairingCaregiverVerifyTitle => 'Pair Caregiver Account';

  @override
  String get pairingCaregiverNameLabel => 'Caregiver Name';

  @override
  String get pairingOtpInputLabel => 'Enter 6-digit OTP code';

  @override
  String get pairingVerifyButton => 'Verify & Pair Securely';

  @override
  String pairingActiveSessionBadge(String name) {
    return 'Paired caregiver: $name';
  }

  @override
  String get pairingUnpairButton => 'Unpair Device';

  @override
  String get pairingSuccessMessage => 'Secure pairing completed';

  @override
  String get pairingErrorInvalidOtp => 'Invalid pairing code.';

  @override
  String get pairingErrorExpiredOtp =>
      'Pairing code expired (10 minutes). Generate a new code.';

  @override
  String get pairingErrorUsedOtp =>
      'Pairing code already used. Generate a new code.';

  @override
  String get pairingErrorNameRequired =>
      'Please enter the caregiver name first.';

  @override
  String get modeSwitchSectionTitle => 'Switch Experience Mode';

  @override
  String get modeSwitchToCaregiver => 'Open Caregiver Dashboard';

  @override
  String get modeSwitchToElder => 'Return to Elder Mode';

  @override
  String get caregiverDashboardTitle => 'Caregiver Dashboard';

  @override
  String get caregiverOpenPairingAction => 'Pairing & Elder Mode';

  @override
  String get caregiverLockedTitle => 'Access Protected by Pairing (RBAC)';

  @override
  String get caregiverLockedBody =>
      'Only a verified paired caregiver can view logs, edit alarm schedules, or manage emergency contacts.';

  @override
  String get caregiverLockedAction => 'Pair via OTP / QR';

  @override
  String get caregiverLiveStatusTitle => 'Live Status & Device Heartbeat';

  @override
  String caregiverBatteryLabel(int percent) {
    return 'Battery Level: $percent%';
  }

  @override
  String get caregiverLowBatteryWarning =>
      'Warning: Elder phone battery is below 15%.';

  @override
  String get caregiverDeviceOnline => 'Online';

  @override
  String get caregiverDeviceOffline => 'Offline';

  @override
  String caregiverPendingSyncBadge(int count) {
    return 'Pending sync: $count';
  }

  @override
  String get caregiverPrivacyLocationTitle => 'Privacy & Location Sharing';

  @override
  String get caregiverPrivacyLocationRule =>
      'No background tracking. Location is shared only during active unacknowledged escalation with consent.';

  @override
  String get caregiverPrivacyLocationConsentLabel =>
      'Allow location sharing during emergencies only';

  @override
  String get caregiverPrivacyLocationActive =>
      'Location Sharing: ACTIVE (Escalation)';

  @override
  String get caregiverPrivacyLocationInactive =>
      'Location Sharing: OFF (Privacy Default)';

  @override
  String get caregiverScheduleTitle => 'Daily Check-In & Escalation Schedule';

  @override
  String caregiverDailyCheckInTime(String time) {
    return 'Daily check-in time: $time';
  }

  @override
  String caregiverEscalationWindows(int m1, int m2, int m3) {
    return 'Escalation: Stage 1 (${m1}m) -> Stage 2 (${m2}m) -> Stage 3 (${m3}m)';
  }

  @override
  String get caregiverEditTimeButton => 'Change Daily Time';

  @override
  String get caregiverScheduleUpdatedMsg =>
      'Schedule updated and logged in security audit';

  @override
  String get caregiverContactsTitle => 'Emergency Contacts (E.164)';

  @override
  String get caregiverAddContactButton => 'Add Contact';

  @override
  String get caregiverNoContacts => 'No emergency contacts added yet.';

  @override
  String get caregiverContactNameLabel => 'Name';

  @override
  String get caregiverContactRelationLabel => 'Relationship';

  @override
  String get caregiverContactPhoneLabel =>
      'International Phone (e.g. +201012345678)';

  @override
  String get caregiverInvalidPhoneError =>
      'Enter a valid E.164 phone number starting with +.';

  @override
  String get caregiverSaveButton => 'Save';

  @override
  String get caregiverCancelButton => 'Cancel';

  @override
  String get caregiverLogsTitle => 'Check-In & Security Audit Logs';

  @override
  String get caregiverNoLogs => 'No logs recorded yet.';

  @override
  String get caregiverSimulationTitle => 'Escalation Verification Tools';

  @override
  String get caregiverTriggerStage1Button => 'Test Alarm Ring (Stage 1)';

  @override
  String get caregiverAdvanceStageButton => 'Advance Escalation Stage';

  @override
  String get caregiverEmergencyAlertCooldownMsg =>
      'Emergency alert already sent. Rate-limited for 5 minutes.';

  @override
  String get caregiverEmergencyAlertSentMsg =>
      'Emergency alert recorded for emergency contacts.';

  @override
  String get caregiverSyncNowButton => 'Sync Now';

  @override
  String get caregiverSyncSuccessMsg =>
      'Pending records synced with server successfully.';

  @override
  String get caregiverSyncNotConfiguredMsg =>
      'Running in offline-local mode (server URL not configured yet).';

  @override
  String elderDailySlotsBadge(String slots) {
    return 'Daily check-in times: $slots';
  }

  @override
  String get caregiverAddSlotButton => 'Add Alarm Time';

  @override
  String get caregiverIntervalPresetButton => 'Set Interval Preset';

  @override
  String get caregiverPresetDialogTitle => 'Choose Daily Check-In Intervals';

  @override
  String get caregiverPreset2x => 'Twice daily (09:00 & 21:00)';

  @override
  String get caregiverPreset3x =>
      '3 times daily every 6h (09:00, 15:00, 21:00)';

  @override
  String get caregiverPreset4x =>
      '4 times daily every 4h (09:00, 13:00, 17:00, 21:00)';

  @override
  String caregiverSlotOverlapError(int minutes) {
    return 'Cannot add overlapping alarm; leave at least $minutes minutes between alarms.';
  }

  @override
  String get caregiverAutoDispatchNote =>
      'If any check-in expires unanswered, the server automatically calls and messages the contacts below in order.';

  @override
  String get caregiverContactTelegramLabel =>
      'Telegram @username for free voice call (optional)';

  @override
  String get caregiverInvalidTelegramError =>
      'Enter a valid Telegram @username or leave blank.';

  @override
  String get caregiverFcmReadyBadge => 'Firebase Push: Active';

  @override
  String get caregiverFcmPendingSetupBadge => 'Firebase Push: Awaiting config';

  @override
  String get appGateClockWarningTitle => 'Device Clock Is Out of Sync';

  @override
  String appGateClockWarningBody(int minutes) {
    return 'Detected a $minutes-minute difference between your phone clock and server time. Enable Automatic Date & Time in system settings so alarms ring on schedule.';
  }

  @override
  String get appGateRecheckButton => 'Recheck Now';

  @override
  String get appGateContinueAnywayButton => 'Continue Anyway';

  @override
  String get appGateMaintenanceTitle => 'Scheduled Maintenance in Progress';

  @override
  String get appGateMaintenanceDefaultBody =>
      'Tameni cloud services are undergoing brief maintenance. Local offline check-in alarms remain available.';

  @override
  String get appGateUpdateRequiredTitle => 'App Update Required';

  @override
  String appGateUpdateRequiredBody(String minVersion, String latestVersion) {
    return 'Your app version is below the minimum supported version ($minVersion). Please update to $latestVersion for reliable sync and alerts.';
  }

  @override
  String get appGateContinueOfflineButton => 'Continue Offline';

  @override
  String get appGateBiometricTitle => 'Caregiver Dashboard Protected';

  @override
  String get appGateBiometricBody =>
      'Verify with Fingerprint or Face ID to protect alarm schedules and emergency contacts.';

  @override
  String get appGateBiometricReason =>
      'Authenticate to open Tameni Caregiver Dashboard';

  @override
  String get appGateBiometricUnlockButton => 'Unlock with Biometrics';

  @override
  String get appGateBiometricFailedMsg =>
      'Authentication was not verified. Please try again.';

  @override
  String get caregiverBiometricTitle => 'Biometric Protection (Caregiver Mode)';

  @override
  String get caregiverBiometricRule =>
      'Protects schedules and emergency contacts with Fingerprint or Face ID while keeping Elder Mode immediately accessible.';

  @override
  String get caregiverBiometricSwitchLabel => 'Enable Biometric Lock';

  @override
  String get caregiverBiometricUnavailableNote =>
      'Biometric authentication is not available or enrolled on this device.';

  @override
  String get caregiverBiometricEnabledMsg => 'Caregiver biometric lock enabled';

  @override
  String get caregiverBiometricDisabledMsg =>
      'Caregiver biometric lock disabled';
}
