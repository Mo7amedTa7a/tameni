const fs = require('fs');
const path = require('path');
const { cert, getApps, initializeApp } = require('firebase-admin/app');
const { getMessaging } = require('firebase-admin/messaging');
const { getEnv } = require('../config/env');
const Caregiver = require('../models/Caregiver');

function maskToken(token) {
  if (typeof token !== 'string' || token.length < 6) {
    return 'fcm_***';
  }
  return `fcm_***${token.slice(-6)}`;
}

function resolveServiceAccount() {
  const { firebaseServiceAccountJson, firebaseServiceAccountPath } = getEnv();
  if (firebaseServiceAccountJson) {
    try {
      return JSON.parse(firebaseServiceAccountJson);
    } catch (err) {
      console.warn('Invalid FIREBASE_SERVICE_ACCOUNT_JSON:', err.message);
      return null;
    }
  }

  const resolvedPath = path.resolve(
    __dirname,
    '../../',
    firebaseServiceAccountPath
  );
  if (!fs.existsSync(resolvedPath)) {
    return null;
  }

  try {
    return JSON.parse(fs.readFileSync(resolvedPath, 'utf8'));
  } catch (err) {
    console.warn(
      `Failed to parse Firebase service account at ${resolvedPath}:`,
      err.message
    );
    return null;
  }
}

function ensureFirebaseAdminInitialized() {
  if (getApps().length > 0) {
    return true;
  }
  const serviceAccount = resolveServiceAccount();
  if (!serviceAccount) {
    return false;
  }
  try {
    initializeApp({
      credential: cert(serviceAccount),
    });
    return true;
  } catch (err) {
    console.warn('Firebase Admin initialization failed:', err.message);
    return false;
  }
}

function isFcmConfigured() {
  if (getApps().length > 0) {
    return true;
  }
  return resolveServiceAccount() !== null;
}

/**
 * Sends high-priority Firebase Cloud Messaging push alerts to all paired caregivers.
 */
async function sendFcmToPairedCaregivers({
  elderId,
  title,
  body,
  data = {},
  isEmergency = true,
  messagingImpl = null,
}) {
  const caregivers = await Caregiver.find({
    elderId,
    isVerified: true,
  }).lean();

  const tokenSet = new Set();
  for (const caregiver of caregivers) {
    for (const token of caregiver.fcmTokens || []) {
      if (typeof token === 'string' && token.trim()) {
        tokenSet.add(token.trim());
      }
    }
  }

  const tokens = Array.from(tokenSet);
  if (tokens.length === 0) {
    return [];
  }

  const messaging =
    messagingImpl ||
    (ensureFirebaseAdminInitialized() ? getMessaging() : null);
  const now = new Date();

  if (!messaging) {
    return tokens.map((token) => ({
      channel: 'firebase_fcm',
      maskedRecipient: maskToken(token),
      status: 'fcm_not_configured',
      timestamp: now,
    }));
  }

  const deliveries = [];
  for (const token of tokens) {
    try {
      await messaging.send({
        token,
        notification: { title, body },
        data: Object.fromEntries(
          Object.entries(data).map(([k, v]) => [k, String(v)])
        ),
        android: {
          priority: 'high',
          notification: {
            channelId: isEmergency
              ? 'tameni_urgent_escalation_channel'
              : 'tameni_gentle_checkin_channel',
            priority: 'max',
            defaultSound: true,
            defaultVibrateTimings: true,
          },
        },
        apns: {
          headers: { 'apns-priority': '10' },
          payload: {
            aps: {
              sound: 'default',
              'interruption-level': isEmergency
                ? 'critical'
                : 'time-sensitive',
            },
          },
        },
      });
      deliveries.push({
        channel: 'firebase_fcm',
        maskedRecipient: maskToken(token),
        status: 'dispatched',
        timestamp: now,
      });
    } catch (err) {
      if (err && err.code === 'messaging/registration-token-not-registered') {
        await Caregiver.updateMany(
          { elderId },
          { $pull: { fcmTokens: token } }
        );
      }
      deliveries.push({
        channel: 'firebase_fcm',
        maskedRecipient: maskToken(token),
        status: (err && err.code) || 'fcm_error',
        timestamp: now,
      });
    }
  }

  return deliveries;
}

module.exports = {
  isFcmConfigured,
  maskToken,
  sendFcmToPairedCaregivers,
};
