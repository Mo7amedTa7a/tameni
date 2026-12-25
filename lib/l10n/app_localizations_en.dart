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

  @override
  String wakeCountdownMinutesRemaining(int minutes) {
    return 'Time left before notifying family: $minutes min';
  }

  @override
  String get caregiverReminderStyleLabel => 'Daily Check-In Reminder Style';

  @override
  String get caregiverReminderStyleCall => 'Full-Screen Call';

  @override
  String get caregiverReminderStyleNotification => 'Standard Notification';

  @override
  String caregiverStage2DelayLabel(int hours) {
    return 'Stage 2 (personal message after unanswered alert): ${hours}h';
  }

  @override
  String caregiverStage2HoursOption(int hours) {
    return '${hours}h';
  }

  @override
  String get caregiverContactPersonalMsgLabel =>
      'Private personal message (sent only in Stage 2 — optional)';

  @override
  String get caregiverPersonalMessageSavedBadge =>
      'Encrypted personal message saved';

  @override
  String get elderSosButtonLabel => 'Emergency SOS';

  @override
  String sosCountdownTitle(int seconds) {
    return 'Sending SOS in ${seconds}s...';
  }

  @override
  String get sosCountdownSubtitle =>
      'Tapped by mistake? Press the green Cancel button immediately.';

  @override
  String get sosCountdownCancelButton => 'Cancel — I Am Safe';

  @override
  String get sosQuotaExceededMsg =>
      'Daily SOS limit reached (2 alerts per 24 hours).';

  @override
  String get sosActiveTitle => 'Active SOS Distress Mode';

  @override
  String get sosActiveSubtitle =>
      'Emergency contacts have been alerted. Tap below as soon as you are safe.';

  @override
  String sosActiveRemainingMinutes(int minutes) {
    return 'Active SOS time remaining: $minutes min';
  }

  @override
  String get sosActiveNearbyBroadcastBadge => 'Broadcasting to nearby users';

  @override
  String get sosActiveResolveButton => 'I Am Safe Now — End SOS';

  @override
  String get sosCallEmergencyPoliceButton => 'Call Emergency Police (122)';

  @override
  String get nearbySosScreenTitle => 'Nearby SOS Alerts';

  @override
  String get nearbySosRefreshAction => 'Refresh nearby alerts';

  @override
  String get nearbySosPrivacyTitle => 'Nearby Broadcast Settings';

  @override
  String get nearbySosPrivacyDesc =>
      'Strictly opt-in. Only when enabled will your active SOS be broadcast to nearby Tameni users.';

  @override
  String get nearbySosBroadcastSwitchLabel =>
      'Broadcast active SOS to nearby users';

  @override
  String get nearbySosSharePhoneSwitchLabel =>
      'Share phone number with nearby responders during SOS only';

  @override
  String get nearbySosScanNowButton => 'Check Nearby SOS Alerts';

  @override
  String get nearbySosNoAlerts => 'No active nearby SOS alerts right now.';

  @override
  String nearbySosDistanceMeters(int meters) {
    return 'Approx. distance: $meters m';
  }

  @override
  String get nearbySosSafetyReminder =>
      'Safety reminder: Prioritize your safety and call emergency police (122) if needed.';

  @override
  String get nearbySosOpenMapsButton => 'Open Directions in Google Maps';

  @override
  String get nearbySosCallRequesterButton => 'Call Requester';

  @override
  String get nearbySosReportAbuseButton => 'Report Abuse';

  @override
  String get nearbySosReportSuccessMsg => 'Abuse report submitted for review.';

  @override
  String get nearbySosReportFailedMsg => 'Could not submit report right now.';

  @override
  String get oemGuideTitle => 'Manufacturer Background & Lock-Screen Guide';

  @override
  String get oemGuideSubtitle =>
      'Some Android brands restrict background alarms. Follow your phone brand steps:';

  @override
  String get oemHuaweiTitle => 'Huawei / Honor';

  @override
  String get oemHuaweiSteps =>
      'Settings -> Battery -> App Launch -> disable Manage Automatically for Tameni and enable Auto-launch & Background.';

  @override
  String get oemXiaomiTitle => 'Xiaomi / Redmi / POCO';

  @override
  String get oemXiaomiSteps =>
      'Settings -> Apps -> Tameni -> enable Autostart, Display on Lock Screen, and Display Pop-up Windows in Background.';

  @override
  String get oemOppoVivoTitle => 'Oppo / Realme / Vivo';

  @override
  String get oemOppoVivoSteps =>
      'Settings -> App Management -> Tameni -> Battery Usage -> allow Background Activity & Auto-launch.';

  @override
  String get oemSamsungTitle => 'Samsung';

  @override
  String get oemSamsungSteps =>
      'Settings -> Apps -> Tameni -> Battery -> choose Unrestricted.';

  @override
  String get onboardingScreenTitle => 'Tameni Interactive Guide';

  @override
  String get onboardingStep1Title => 'One-Tap Daily Check-In';

  @override
  String get onboardingStep1Body =>
      'Each day at the scheduled time, tap the green I Am Safe button to reassure your family — works 100% offline.';

  @override
  String get onboardingStep2Title => 'Smart Automatic Escalation';

  @override
  String get onboardingStep2Body =>
      'If unanswered, alarms escalate step-by-step and the server alerts your family with a temporary status link.';

  @override
  String get onboardingStep3Title => 'Safe Instant SOS';

  @override
  String get onboardingStep3Body =>
      'In emergencies, SOS starts a 3-second cancellable countdown to prevent accidental triggers before alerting contacts.';

  @override
  String get onboardingStep4Title => 'Strict Privacy by Default';

  @override
  String get onboardingStep4Body =>
      'No continuous background location tracking. Location is shared only during consented emergencies and revoked once safe.';

  @override
  String get onboardingTestSoundButton => 'Test Alarm Sound';

  @override
  String get onboardingNextButton => 'Next';

  @override
  String get onboardingFinishButton => 'Start Using Tameni';

  @override
  String get notificationsScreenTitle => 'Notifications Log';

  @override
  String get notificationsMarkAllReadButton => 'Mark All Read';

  @override
  String get notificationsEmptyText => 'No notifications recorded yet.';

  @override
  String get privacyPolicyScreenTitle => 'Privacy Policy & Terms';

  @override
  String get privacySectionLocationTitle => 'Emergency-Only Location';

  @override
  String get privacySectionLocationBody =>
      'Tameni never performs continuous background tracking. Location is captured only with explicit consent during active escalation or confirmed SOS and revoked once confirmed safe.';

  @override
  String get privacySectionStorageTitle =>
      'Encrypted Storage & Personal Messages';

  @override
  String get privacySectionStorageBody =>
      'Tokens, emergency contacts, and personal messages are stored in OS-encrypted storage (Android Keystore / iOS Keychain) with cleartext backup disabled and HTTPS/TLS enforced.';

  @override
  String get privacySectionNearbyTitle => 'Optional Nearby SOS Broadcast';

  @override
  String get privacySectionNearbyBody =>
      'Nearby broadcast is disabled by default. Sharing a phone number requires separate consent and ends automatically when SOS resolves.';

  @override
  String get privacySectionDeletionTitle =>
      'Data Retention & Permanent Deletion';

  @override
  String get privacySectionDeletionBody =>
      'You may log out anytime to revoke your session or permanently delete your account from Profile Settings, purging all records immediately.';

  @override
  String get accountScreenTitle => 'Profile, Language & Account';

  @override
  String get accountProfileSectionTitle => 'Profile Details';

  @override
  String get accountDeviceNameLabel => 'Elder Device Name';

  @override
  String get accountFullNameLabel => 'Full Name (optional)';

  @override
  String get accountAgeLabel => 'Age (optional)';

  @override
  String get accountPhoneLabel => 'International E.164 Phone (optional)';

  @override
  String get accountGenderMale => 'Male';

  @override
  String get accountGenderFemale => 'Female';

  @override
  String get accountSavedSuccessMsg => 'Profile saved successfully.';

  @override
  String get languageSectionTitle => 'App Language';

  @override
  String get accountSecurityZoneTitle => 'Session Security & Account Deletion';

  @override
  String get accountLogoutButton => 'Log Out & Revoke Session';

  @override
  String get accountLoggedOutMsg => 'Session logged out and revoked.';

  @override
  String get accountDeleteButton => 'Delete Account Permanently';

  @override
  String get accountDeleteConfirmTitle => 'Confirm Permanent Deletion';

  @override
  String get accountDeleteConfirmBody =>
      'This permanently erases all schedules, emergency contacts, and logs and cannot be undone.';

  @override
  String get accountDeletedSuccessMsg =>
      'Account and all associated data permanently deleted.';

  @override
  String get supportScreenTitle => 'Support Tickets';

  @override
  String get supportNewTicketButton => 'New Ticket';

  @override
  String get supportEmptyText =>
      'No support tickets yet. Open a ticket anytime you need assistance.';

  @override
  String get supportStatusNew => 'New';

  @override
  String get supportStatusInProgress => 'In Progress';

  @override
  String get supportStatusResolved => 'Resolved';

  @override
  String get supportStatusClosed => 'Closed';

  @override
  String get supportTypeAlarm => 'Alarm or Schedule Issue';

  @override
  String get supportTypeSos => 'SOS or Emergency Alert Issue';

  @override
  String get supportTypePairing => 'Family Pairing Issue';

  @override
  String get supportTypeAccount => 'Account & Privacy';

  @override
  String get supportTypeSuggestion => 'Feature Suggestion';

  @override
  String get supportSubjectLabel => 'Subject';

  @override
  String get supportMessageLabel => 'Details';

  @override
  String get supportSendButton => 'Send';

  @override
  String get supportReplyHint => 'Write your reply...';

  @override
  String get supportCreatedSuccessMsg =>
      'Support ticket submitted successfully.';

  @override
  String get supportPendingOpenTicketError =>
      'You already have an open ticket awaiting reply.';

  @override
  String get supportSubmitFailedMsg => 'Could not submit ticket right now.';

  @override
  String get donationsScreenTitle => 'Support Tameni Service';

  @override
  String get donationsHeaderTitle => 'Help Keep Tameni Free for Seniors';

  @override
  String get donationsHeaderSubtitle =>
      'Optional contributions help cover hosting and emergency notification costs.';

  @override
  String get donationsManualTransferTitle =>
      'Submit Manual Transfer Receipt (InstaPay / Vodafone Cash)';

  @override
  String get donationsReferenceLabel => 'Transaction Reference Code';

  @override
  String get donationsNoteLabel => 'Optional Note';

  @override
  String get donationsSubmitReceiptButton => 'Submit Receipt for Review';

  @override
  String get donationsReferenceRequiredError =>
      'Enter a valid reference code (at least 4 characters).';

  @override
  String get donationsSubmittedSuccessMsg =>
      'Thank you! Your receipt was recorded in the audit log for review.';

  @override
  String get donationsSubmittedFailedMsg =>
      'Could not submit receipt right now.';

  @override
  String get caregiverServicesHubTitle => 'Additional Safety & Support Tools';

  @override
  String get caregiverLockNotificationSwitchLabel =>
      'Persistent Lock-Screen SOS Shortcut (Android)';

  @override
  String get caregiverOpenOemGuideButton => 'OEM Background & Battery Guide';

  @override
  String get caregiverOpenAccountButton => 'Profile, Language & Account';

  @override
  String get caregiverOpenSupportButton => 'Support Tickets';

  @override
  String get caregiverOpenDonationsButton => 'Support the Service';

  @override
  String get caregiverOpenOnboardingButton => 'Interactive Guide';

  @override
  String get caregiverOpenPrivacyButton => 'Privacy Policy & Terms';

  @override
  String get caregiverOpenNotificationsButton => 'Notifications Log';

  @override
  String get caregiverOpenNearbySosButton => 'Nearby SOS Alerts';

  @override
  String get nationalIdScreenTitle => 'National ID Sign Up & Login';

  @override
  String get nationalIdPrivacyNotice =>
      'Strict Privacy: Egyptian National IDs are hashed with SHA-256 and are never stored or shown in plaintext.';

  @override
  String get nationalIdCurrentRegisteredLabel => 'Registered National ID';

  @override
  String get nationalIdAccountCardSubtitle =>
      'Register with your 14-digit Egyptian National ID to sync your profile, schedules, and family pairing across phones.';

  @override
  String get nationalIdOpenScreenButton => 'Sign Up / Log In with National ID';

  @override
  String get nationalIdRegisterTab => 'Create Account';

  @override
  String get nationalIdLoginTab => 'Sign In';

  @override
  String get nationalIdFullNameLabel => 'Full Name';

  @override
  String get nationalIdFieldLabel => 'Egyptian National ID (14 digits)';

  @override
  String get nationalIdFieldHint => 'Example: 28506150101234';

  @override
  String nationalIdPreviewAgeGender(int age, String gender) {
    return 'Age: $age yrs • Gender: $gender';
  }

  @override
  String get nationalIdPinLabel => 'Secret PIN (4+ characters)';

  @override
  String get nationalIdPinHint =>
      'Enter a memorable PIN to recover your account later';

  @override
  String get nationalIdRegisterButton => 'Create National ID Account';

  @override
  String get nationalIdLoginButton => 'Sign In with National ID';

  @override
  String get nationalIdRegisterSuccessMsg =>
      'Account created securely with your National ID.';

  @override
  String get nationalIdLoginSuccessMsg =>
      'Signed in and restored your profile & schedule.';

  @override
  String get nationalIdErrorNameRequired => 'Please enter your full name.';

  @override
  String get nationalIdErrorInvalidId =>
      'Invalid 14-digit Egyptian National ID (check birth date & governorate code).';

  @override
  String get nationalIdErrorInvalidPin =>
      'Please enter a PIN of at least 4 characters.';

  @override
  String get nationalIdErrorAlreadyRegistered =>
      'This National ID is already registered. Switched to Sign In.';

  @override
  String get nationalIdErrorInvalidCredentials =>
      'Incorrect National ID or PIN.';

  @override
  String get nationalIdErrorNetwork =>
      'Unable to reach the server right now. Check your internet connection.';

  @override
  String get blockedScreenTitle => 'Account Suspended';

  @override
  String get blockedScreenHeading => 'This account is temporarily suspended';

  @override
  String get blockedScreenDefaultReason =>
      'Access to this account has been restricted for safety reasons. Please contact Support.';

  @override
  String pairingMonitoringElderLabel(String elderName) {
    return 'Monitoring: $elderName';
  }

  @override
  String get pairingLinkedFamilyTitle => 'Family Members Paired to This Phone';

  @override
  String get pairingOfflineTokenWarning =>
      'Warning: Server unreachable. This code is local-only and will not work on another phone. Check internet and regenerate.';

  @override
  String get pairingOtpCopiedMsg => '6-digit pairing code copied.';

  @override
  String get pairingCopyOtpButton => 'Copy Code';

  @override
  String get pairingQrCopiedMsg => 'Pairing QR link copied.';

  @override
  String get pairingCopyQrLinkButton => 'Copy QR Link';

  @override
  String get pairingTwoPhoneHint =>
      'On the senior\'s phone tap \'Generate New Pairing Code\', then enter your name and the 6 digits here on your phone.';

  @override
  String get pairingAdvancedOptionsToggle =>
      'Optional Verification (National ID or QR Link)';

  @override
  String get pairingOptionalElderNidLabel =>
      'Senior\'s National ID (optional extra match)';

  @override
  String get pairingOptionalQrPasteLabel =>
      'Paste QR Link (optional: tameni://pair?...)';

  @override
  String get pairingPasteClipboardTooltip => 'Paste from clipboard';

  @override
  String get pairingErrorNetwork =>
      'Could not reach server to verify pairing code. Check your internet connection.';

  @override
  String get caregiverRefreshRemoteTooltip =>
      'Refresh senior status from server';

  @override
  String caregiverActiveRemoteSosBanner(String elderName) {
    return 'ACTIVE EMERGENCY SOS from $elderName right now!';
  }

  @override
  String caregiverLastLiveSyncBadge(String time) {
    return 'Live synced: $time';
  }

  @override
  String get wakeIncomingCallBadge => 'Incoming Safety Call — Ringing...';

  @override
  String get wakeReturnToDashboardButton => 'Back to Caregiver Dashboard';

  @override
  String caregiverSlotsCountBadge(int count, int max) {
    return '$count / $max slots';
  }

  @override
  String get caregiverTapSlotToEditHint =>
      'Tap any time chip to edit, or × to remove (up to 12 daily alarms).';

  @override
  String get caregiverEscalationSpeedLabel => 'Escalation Speed';

  @override
  String get caregiverSpeedFastTest => 'Fast Test (2m/2m/2m)';

  @override
  String get caregiverSpeedMedium => 'Medium (10m/10m/10m)';

  @override
  String get caregiverSpeedStandard => 'Standard (30m/15m/15m)';

  @override
  String get caregiverQuickTestIn1MinButton => 'Real Alarm in 1 Min';

  @override
  String caregiverQuickTestScheduledMsg(String time) {
    return 'Real alarm scheduled for $time — wait 1 minute for the fake call & ringtone.';
  }
}
