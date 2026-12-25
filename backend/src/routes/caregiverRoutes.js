const express = require('express');
const mongoose = require('mongoose');
const { getEnv } = require('../config/env');
const {
  requireAuth,
  requireVerifiedCaregiver,
} = require('../middleware/auth');
const Caregiver = require('../models/Caregiver');
const CaregiverAlert = require('../models/CaregiverAlert');
const CheckInCycle = require('../models/CheckInCycle');
const Elder = require('../models/Elder');
const EmergencyContact = require('../models/EmergencyContact');
const SecurityAuditLog = require('../models/SecurityAuditLog');
const SosAlert = require('../models/SosAlert');
const { dispatchEmergencyToContacts } = require('../services/emergencyDispatcher');
const { maskToken } = require('../services/fcmService');
const { runWatchdogSweep } = require('../services/serverWatchdog');
const { asyncHandler } = require('../utils/asyncHandler');
const {
  maskPhone,
  sanitizeTelegramUsername,
  sanitizeToE164,
} = require('../utils/phoneSanitizer');
const { normalizeAndValidateSlots } = require('../utils/scheduleValidator');

const router = express.Router();

const caregiverGuard = [requireAuth, requireVerifiedCaregiver];

router.get(
  '/elders/:elderId/dashboard',
  ...caregiverGuard,
  asyncHandler(async (req, res) => {
    const elder = await Elder.findOne({ elderId: req.params.elderId }).lean();
    if (!elder) {
      return res.status(404).json({
        error: 'ELDER_NOT_FOUND',
        message: 'Elder record not found.',
      });
    }

    const now = new Date();
    const [recentCycles, recentAlerts, contacts, auditLogs, activeSos] =
      await Promise.all([
        CheckInCycle.find({ elderId: elder.elderId })
          .sort({ stageEnteredAt: -1 })
          .limit(20)
          .lean(),
        CaregiverAlert.find({ elderId: elder.elderId })
          .sort({ createdAt: -1 })
          .limit(20)
          .lean(),
        EmergencyContact.find({ elderId: elder.elderId })
          .sort({ updatedAt: -1 })
          .lean(),
        SecurityAuditLog.find({ elderId: elder.elderId })
          .sort({ timestamp: -1 })
          .limit(30)
          .lean(),
        SosAlert.findOne({
          elderId: elder.elderId,
          status: 'active',
          expiresAt: { $gt: now },
        })
          .sort({ createdAt: -1 })
          .lean(),
      ]);

    return res.status(200).json({
      elderId: elder.elderId,
      deviceName: elder.deviceName,
      nationalIdMasked: elder.nationalIdMasked || null,
      profile: elder.profile || null,
      isBlocked: Boolean(elder.isBlocked),
      blockedReason: elder.blockedReason || '',
      schedule: elder.schedule,
      locationConsentEnabled: elder.locationConsentEnabled,
      biometricLockEnabled: Boolean(elder.biometricLockEnabled),
      latestHeartbeat: elder.latestHeartbeat,
      activeSos,
      recentCycles,
      recentAlerts,
      auditLogs,
      emergencyContacts: contacts.map((c) => ({
        id: c.clientContactId || c._id.toString(),
        name: c.name,
        relationship: c.relationship,
        maskedPhone: c.maskedPhone,
        telegramUsername: c.telegramUsername,
        hasPersonalMessage: Boolean(c.personalMessage),
        updatedByActorId: c.updatedByActorId,
        updatedAt: c.updatedAt,
      })),
    });
  })
);

router.put(
  '/elders/:elderId/schedule',
  ...caregiverGuard,
  asyncHandler(async (req, res) => {
    const elder = await Elder.findOne({ elderId: req.params.elderId });
    if (!elder) {
      return res.status(404).json({
        error: 'ELDER_NOT_FOUND',
        message: 'Elder record not found.',
      });
    }

    const { minSlotBufferMinutes } = getEnv();
    const fallbackHour =
      req.body?.hour !== undefined ? Number(req.body.hour) : elder.schedule.hour;
    const fallbackMinute =
      req.body?.minute !== undefined
        ? Number(req.body.minute)
        : elder.schedule.minute;
    const stage1Minutes = Number(
      req.body?.stage1Minutes ?? elder.schedule.stage1Minutes ?? 30
    );
    const stage2Minutes = Number(
      req.body?.stage2Minutes ?? elder.schedule.stage2Minutes ?? 15
    );
    const stage3Minutes = Number(
      req.body?.stage3Minutes ?? elder.schedule.stage3Minutes ?? 15
    );
    const isEnabled =
      typeof req.body?.isEnabled === 'boolean' ? req.body.isEnabled : true;
    const reminderStyle =
      req.body?.reminderStyle === 'notification' ||
      req.body?.reminderStyle === 'full_screen_call'
        ? req.body.reminderStyle
        : elder.schedule.reminderStyle || 'full_screen_call';
    const stage2AfterMinutes = Number(
      req.body?.stage2AfterMinutes ?? elder.schedule.stage2AfterMinutes ?? 2880
    );
    const timezoneOffsetMinutes = Number.isFinite(
      Number(req.body?.timezoneOffsetMinutes)
    )
      ? Number(req.body.timezoneOffsetMinutes)
      : elder.schedule.timezoneOffsetMinutes ?? 120;

    if (
      !Number.isInteger(stage1Minutes) ||
      stage1Minutes < 1 ||
      !Number.isInteger(stage2Minutes) ||
      stage2Minutes < 1 ||
      !Number.isInteger(stage3Minutes) ||
      stage3Minutes < 1 ||
      !Number.isInteger(stage2AfterMinutes) ||
      stage2AfterMinutes < 1
    ) {
      return res.status(400).json({
        error: 'INVALID_SCHEDULE',
        message: 'Positive integer stage delays are required.',
      });
    }

    const validation = normalizeAndValidateSlots({
      slots: req.body?.slots,
      fallbackHour,
      fallbackMinute,
      stage1Minutes,
      stage2Minutes,
      stage3Minutes,
      minBufferMinutes: minSlotBufferMinutes,
    });

    if (!validation.valid) {
      return res.status(400).json({
        error: validation.error,
        message: validation.message,
        minGapMinutes: validation.minGapMinutes,
      });
    }

    const primarySlot = validation.slots[0];
    const now = new Date();
    elder.schedule = {
      hour: primarySlot.hour,
      minute: primarySlot.minute,
      slots: validation.slots,
      timezoneOffsetMinutes,
      isEnabled,
      stage1Minutes,
      stage2Minutes,
      stage3Minutes,
      reminderStyle,
      stage2AfterMinutes,
      updatedAt: now,
      updatedByActorId: req.auth.sub,
    };
    await elder.save();

    const formattedSlots = validation.slots
      .map(
        (s) =>
          `${String(s.hour).padStart(2, '0')}:${String(s.minute).padStart(
            2,
            '0'
          )}`
      )
      .join(', ');

    await SecurityAuditLog.create({
      elderId: elder.elderId,
      action: 'SCHEDULE_UPDATED',
      actorId: req.auth.sub,
      actorRole: 'caregiver',
      summary: `Daily slots=[${formattedSlots}] (${stage1Minutes}m/${stage2Minutes}m/${stage3Minutes}m).`,
      timestamp: now,
    });

    return res.status(200).json({ schedule: elder.schedule });
  })
);

router.put(
  '/elders/:elderId/privacy/location-consent',
  ...caregiverGuard,
  asyncHandler(async (req, res) => {
    if (typeof req.body?.enabled !== 'boolean') {
      return res.status(400).json({
        error: 'INVALID_CONSENT_FLAG',
        message: 'enabled boolean is required.',
      });
    }

    const elder = await Elder.findOne({ elderId: req.params.elderId });
    if (!elder) {
      return res.status(404).json({
        error: 'ELDER_NOT_FOUND',
        message: 'Elder record not found.',
      });
    }

    const now = new Date();
    elder.locationConsentEnabled = req.body.enabled;
    await elder.save();

    await SecurityAuditLog.create({
      elderId: elder.elderId,
      action: 'PRIVACY_LOCATION_CONSENT_UPDATED',
      actorId: req.auth.sub,
      actorRole: 'caregiver',
      summary: `Emergency-only location consent set to ${req.body.enabled}.`,
      timestamp: now,
    });

    return res.status(200).json({
      locationConsentEnabled: elder.locationConsentEnabled,
    });
  })
);

router.put(
  '/elders/:elderId/security/biometric',
  ...caregiverGuard,
  asyncHandler(async (req, res) => {
    if (typeof req.body?.enabled !== 'boolean') {
      return res.status(400).json({
        error: 'INVALID_BIOMETRIC_FLAG',
        message: 'enabled boolean is required.',
      });
    }

    const elder = await Elder.findOne({ elderId: req.params.elderId });
    if (!elder) {
      return res.status(404).json({
        error: 'ELDER_NOT_FOUND',
        message: 'Elder record not found.',
      });
    }

    const now = new Date();
    elder.biometricLockEnabled = req.body.enabled;
    await elder.save();

    await SecurityAuditLog.create({
      elderId: elder.elderId,
      action: 'BIOMETRIC_LOCK_UPDATED',
      actorId: req.auth.sub,
      actorRole: 'caregiver',
      summary: `Caregiver biometric lock set to ${req.body.enabled}.`,
      timestamp: now,
    });

    return res.status(200).json({
      biometricLockEnabled: elder.biometricLockEnabled,
    });
  })
);

router.get(
  '/elders/:elderId/emergency-contacts',
  ...caregiverGuard,
  asyncHandler(async (req, res) => {
    const contacts = await EmergencyContact.find({ elderId: req.params.elderId })
      .sort({ updatedAt: -1 })
      .lean();

    return res.status(200).json({
      contacts: contacts.map((c) => ({
        id: c._id.toString(),
        clientContactId: c.clientContactId,
        name: c.name,
        relationship: c.relationship,
        maskedPhone: c.maskedPhone,
        telegramUsername: c.telegramUsername,
        hasPersonalMessage: Boolean(c.personalMessage),
        updatedByActorId: c.updatedByActorId,
        updatedAt: c.updatedAt,
      })),
    });
  })
);

router.post(
  '/elders/:elderId/emergency-contacts',
  ...caregiverGuard,
  asyncHandler(async (req, res) => {
    const name = typeof req.body?.name === 'string' ? req.body.name.trim() : '';
    const relationship =
      typeof req.body?.relationship === 'string'
        ? req.body.relationship.trim()
        : '';
    const e164Phone = sanitizeToE164(req.body?.phone);
    const telegramUsername = sanitizeTelegramUsername(
      req.body?.telegramUsername
    );
    const rawPersonalMessage =
      typeof req.body?.personalMessage === 'string'
        ? req.body.personalMessage.trim()
        : '';
    const personalMessage = rawPersonalMessage
      ? rawPersonalMessage.slice(0, 500)
      : null;
    const clientContactId =
      typeof req.body?.clientContactId === 'string' &&
      req.body.clientContactId.trim()
        ? req.body.clientContactId.trim()
        : null;

    if (!name || !relationship) {
      return res.status(400).json({
        error: 'INVALID_CONTACT_INPUT',
        message: 'name and relationship are required.',
      });
    }

    if (!e164Phone) {
      return res.status(400).json({
        error: 'INVALID_E164_PHONE',
        message: 'Phone number must follow valid international E.164 format.',
      });
    }

    if (telegramUsername === 'INVALID') {
      return res.status(400).json({
        error: 'INVALID_TELEGRAM_USERNAME',
        message: 'Telegram username must match @username format.',
      });
    }

    const maskedPhone = maskPhone(e164Phone);
    const now = new Date();
    let created;
    if (clientContactId) {
      created = await EmergencyContact.findOneAndUpdate(
        { elderId: req.params.elderId, clientContactId },
        {
          $set: {
            elderId: req.params.elderId,
            clientContactId,
            name,
            relationship,
            e164Phone,
            maskedPhone,
            telegramUsername,
            personalMessage,
            updatedByActorId: req.auth.sub,
            updatedAt: now,
          },
        },
        { upsert: true, new: true }
      );
    } else {
      created = await EmergencyContact.create({
        elderId: req.params.elderId,
        clientContactId: null,
        name,
        relationship,
        e164Phone,
        maskedPhone,
        telegramUsername,
        personalMessage,
        updatedByActorId: req.auth.sub,
        updatedAt: now,
      });
    }

    await SecurityAuditLog.create({
      elderId: req.params.elderId,
      action: 'EMERGENCY_CONTACT_ADDED',
      actorId: req.auth.sub,
      actorRole: 'caregiver',
      summary: `${name} (${maskedPhone}) added as ${relationship}.`,
      timestamp: now,
    });

    return res.status(201).json({
      id: created._id.toString(),
      clientContactId: created.clientContactId,
      name: created.name,
      relationship: created.relationship,
      e164Phone: created.e164Phone,
      maskedPhone: created.maskedPhone,
      telegramUsername: created.telegramUsername,
      hasPersonalMessage: Boolean(created.personalMessage),
      updatedByActorId: created.updatedByActorId,
      updatedAt: created.updatedAt,
    });
  })
);

router.delete(
  '/elders/:elderId/emergency-contacts/:contactId',
  ...caregiverGuard,
  asyncHandler(async (req, res) => {
    const rawId = req.params.contactId;
    const orFilters = [{ clientContactId: rawId }];
    if (mongoose.isValidObjectId(rawId)) {
      orFilters.push({ _id: rawId });
    }
    const deleted = await EmergencyContact.findOneAndDelete({
      elderId: req.params.elderId,
      $or: orFilters,
    });

    if (!deleted) {
      return res.status(404).json({
        error: 'CONTACT_NOT_FOUND',
        message: 'Emergency contact not found.',
      });
    }

    await SecurityAuditLog.create({
      elderId: req.params.elderId,
      action: 'EMERGENCY_CONTACT_REMOVED',
      actorId: req.auth.sub,
      actorRole: 'caregiver',
      summary: `${deleted.name} (${deleted.maskedPhone}) removed.`,
      timestamp: new Date(),
    });

    return res.status(200).json({ deletedId: req.params.contactId });
  })
);

router.get(
  '/elders/:elderId/check-ins',
  ...caregiverGuard,
  asyncHandler(async (req, res) => {
    const cycles = await CheckInCycle.find({ elderId: req.params.elderId })
      .sort({ stageEnteredAt: -1 })
      .limit(50)
      .lean();
    return res.status(200).json({ cycles });
  })
);

router.get(
  '/elders/:elderId/audit-logs',
  ...caregiverGuard,
  asyncHandler(async (req, res) => {
    const logs = await SecurityAuditLog.find({ elderId: req.params.elderId })
      .sort({ timestamp: -1 })
      .limit(100)
      .lean();
    return res.status(200).json({ logs });
  })
);

router.post(
  '/elders/:elderId/alerts/emergency',
  ...caregiverGuard,
  asyncHandler(async (req, res) => {
    const elder = await Elder.findOne({ elderId: req.params.elderId });
    if (!elder) {
      return res.status(404).json({
        error: 'ELDER_NOT_FOUND',
        message: 'Elder record not found.',
      });
    }

    const { emergencyAlertCooldownMs } = getEnv();
    const now = new Date();
    if (
      elder.lastEmergencyAlertAt &&
      now.getTime() - elder.lastEmergencyAlertAt.getTime() <
        emergencyAlertCooldownMs
    ) {
      return res.status(429).json({
        error: 'EMERGENCY_ALERT_RATE_LIMITED',
        message: 'Emergency alert cooldown active (5 minutes) to prevent alert storms.',
      });
    }

    elder.lastEmergencyAlertAt = now;
    await elder.save();

    const reason =
      typeof req.body?.reason === 'string' && req.body.reason.trim()
        ? req.body.reason.trim()
        : 'Emergency escalation alert triggered.';
    const deliveries = await dispatchEmergencyToContacts({
      elder,
      cycleId: typeof req.body?.cycleId === 'string' ? req.body.cycleId : null,
      reason,
    });

    const alert = await CaregiverAlert.create({
      elderId: elder.elderId,
      cycleId:
        typeof req.body?.cycleId === 'string' ? req.body.cycleId : null,
      type: 'ESCALATED_EMERGENCY',
      message: reason,
      deliveries,
      createdAt: now,
    });

    await SecurityAuditLog.create({
      elderId: elder.elderId,
      action: 'EMERGENCY_ALERT_TRIGGERED',
      actorId: req.auth.sub,
      actorRole: 'caregiver',
      summary: 'Manual/verified emergency alert triggered.',
      timestamp: now,
    });

    return res.status(201).json({ alert, deliveries });
  })
);

router.post(
  '/elders/:elderId/watchdog/evaluate',
  ...caregiverGuard,
  asyncHandler(async (_req, res) => {
    const result = await runWatchdogSweep();
    return res.status(200).json(result);
  })
);

router.put(
  '/elders/:elderId/caregivers/fcm-token',
  ...caregiverGuard,
  asyncHandler(async (req, res) => {
    const fcmToken =
      typeof req.body?.fcmToken === 'string' ? req.body.fcmToken.trim() : '';
    if (fcmToken.length < 10) {
      return res.status(400).json({
        error: 'INVALID_FCM_TOKEN',
        message: 'A valid FCM device registration token is required.',
      });
    }

    const updated = await Caregiver.findOneAndUpdate(
      { caregiverId: req.auth.sub, elderId: req.params.elderId },
      { $addToSet: { fcmTokens: fcmToken } },
      { new: true }
    ).lean();

    if (!updated) {
      return res.status(404).json({
        error: 'CAREGIVER_NOT_FOUND',
        message: 'Verified caregiver profile not found.',
      });
    }

    await SecurityAuditLog.create({
      elderId: req.params.elderId,
      action: 'CAREGIVER_FCM_TOKEN_REGISTERED',
      actorId: req.auth.sub,
      actorRole: 'caregiver',
      summary: `Registered FCM device token (${maskToken(fcmToken)}).`,
      timestamp: new Date(),
    });

    return res.status(200).json({
      registered: true,
      tokenCount: (updated.fcmTokens || []).length,
    });
  })
);

module.exports = router;
