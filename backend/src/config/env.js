require('dotenv').config();

const ALLOWED_STAGES = Object.freeze([
  'IDLE',
  'STAGE_1_GENTLE',
  'STAGE_2_REMINDER',
  'STAGE_3_URGENT',
  'ESCALATED_EMERGENCY',
  'ACKNOWLEDGED',
]);

const ACTIVE_ESCALATION_STAGES = Object.freeze([
  'STAGE_2_REMINDER',
  'STAGE_3_URGENT',
  'ESCALATED_EMERGENCY',
]);

function getEnv() {
  const nodeEnv = process.env.NODE_ENV || 'development';
  const requireHttps =
    process.env.REQUIRE_HTTPS === 'true' || nodeEnv === 'production';

  return {
    port: Number(process.env.PORT || 4000),
    mongoUri: process.env.MONGODB_URI || 'mongodb://127.0.0.1:27017/tameni',
    jwtSecret:
      process.env.JWT_SECRET || 'tameni-dev-secret-change-in-production-32ch',
    nodeEnv,
    requireHttps,
    pairingOtpExpiryMs: 10 * 60 * 1000,
    emergencyAlertCooldownMs: 5 * 60 * 1000,
    lowBatteryThreshold: 15,
    minSlotBufferMinutes: 15,
    watchdogGraceMinutes: Number(process.env.WATCHDOG_GRACE_MINUTES || 2),
    publicBaseUrl: (
      process.env.PUBLIC_BASE_URL || 'https://tameni-theta.vercel.app'
    )
      .trim()
      .replace(/\/+$/, ''),
    cronSecret: (process.env.CRON_SECRET || '').trim(),
    maintenanceMode: process.env.MAINTENANCE_MODE === 'true',
    maintenanceMessage: (process.env.MAINTENANCE_MESSAGE || '').trim(),
    minSupportedVersion: (process.env.MIN_SUPPORTED_VERSION || '1.0.0').trim(),
    latestAppVersion: (process.env.LATEST_APP_VERSION || '1.0.0').trim(),
    twilioAccountSid: (process.env.TWILIO_ACCOUNT_SID || '').trim(),
    twilioAuthToken: (process.env.TWILIO_AUTH_TOKEN || '').trim(),
    twilioFromNumber: (process.env.TWILIO_FROM_NUMBER || '').trim(),
    telegramBotToken: (process.env.TELEGRAM_BOT_TOKEN || '').trim(),
    telegramChatId: (process.env.TELEGRAM_CHAT_ID || '').trim(),
    callMeBotEnabled: process.env.CALLMEBOT_ENABLED
      ? process.env.CALLMEBOT_ENABLED === 'true'
      : nodeEnv !== 'test',
    callMeBotVoiceLang: (
      process.env.CALLMEBOT_VOICE_LANG || 'ar-XA-Standard-B'
    ).trim(),
    callMeBotDefaultUser: (process.env.CALLMEBOT_DEFAULT_USER || '').trim(),
    emergencyWebhookUrl: (process.env.EMERGENCY_WEBHOOK_URL || '').trim(),
    firebaseServiceAccountPath: (
      process.env.FIREBASE_SERVICE_ACCOUNT_PATH || './firebase-service-account.json'
    ).trim(),
    firebaseServiceAccountJson: (
      process.env.FIREBASE_SERVICE_ACCOUNT_JSON || ''
    ).trim(),
  };
}

module.exports = {
  ALLOWED_STAGES,
  ACTIVE_ESCALATION_STAGES,
  getEnv,
};
