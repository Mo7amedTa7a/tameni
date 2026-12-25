const express = require('express');
const {
  ACTIVE_ESCALATION_STAGES,
  ALLOWED_STAGES,
  getEnv,
} = require('../config/env');
const { requireAuth, requireElderSelf } = require('../middleware/auth');
const Caregiver = require('../models/Caregiver');
const CaregiverAlert = require('../models/CaregiverAlert');
const CheckInCycle = require('../models/CheckInCycle');
const Elder = require('../models/Elder');
const SecurityAuditLog = require('../models/SecurityAuditLog');
const { dispatchEmergencyToContacts } = require('../services/emergencyDispatcher');
const { sendFcmToPairedCaregivers } = require('../services/fcmService');
const { revokeActiveStatusLinks } = require('../services/statusLinkService');
const { asyncHandler } = require('../utils/asyncHandler');

const router = express.Router();

function parseLocationPayload(rawLocation) {
  if (!rawLocation || typeof rawLocation !== 'object') {
    return null;
  }
  const lat = Number(rawLocation.latitude);
  const lng = Number(rawLocation.longitude);
  if (
    !Number.isFinite(lat) ||
    !Number.isFinite(lng) ||
    lat < -90 ||
    lat > 90 ||
    lng < -180 ||
    lng > 180
  ) {
    return null;
  }
  return {
    latitude: lat,
    longitude: lng,
    capturedAt: rawLocation.capturedAt
      ? new Date(rawLocation.capturedAt)
      : new Date(),
  };
}

/**
 * Syncs one or more locally persisted offline CheckInCycle snapshots to MongoDB.
 */
router.post(
  '/elders/:elderId/check-ins/sync',
  requireAuth,
  requireElderSelf,
  asyncHandler(async (req, res) => {
    const cycles = Array.isArray(req.body?.cycles) ? req.body.cycles : null;
    if (!cycles) {
      return res.status(400).json({
        error: 'INVALID_SYNC_PAYLOAD',
        message: 'cycles array is required.',
      });
    }

    const elder = await Elder.findOne({ elderId: req.params.elderId });
    if (!elder) {
      return res.status(404).json({
        error: 'ELDER_NOT_FOUND',
        message: 'Elder device record not found.',
      });
    }

    const { emergencyAlertCooldownMs } = getEnv();
    const syncedCycleIds = [];
    const rateLimitedAlertCycleIds = [];

    for (const item of cycles) {
      if (
        !item ||
        typeof item.cycleId !== 'string' ||
        !item.cycleId.trim() ||
        !ALLOWED_STAGES.includes(item.currentStage) ||
        !item.scheduledAt ||
        !item.stageEnteredAt
      ) {
        return res.status(400).json({
          error: 'INVALID_CYCLE_ITEM',
          message: 'Each cycle must include valid cycleId, currentStage, scheduledAt, and stageEnteredAt.',
        });
      }

      let emergencyLocation = null;
      if (item.location != null) {
        const permitted =
          elder.locationConsentEnabled === true &&
          ACTIVE_ESCALATION_STAGES.includes(item.currentStage);
        if (!permitted) {
          return res.status(403).json({
            error: 'LOCATION_NOT_PERMITTED_OUTSIDE_ACTIVE_ESCALATION',
            message:
              'Location sharing is strictly prohibited outside active consented escalation stages.',
          });
        }
        emergencyLocation = parseLocationPayload(item.location);
        if (!emergencyLocation) {
          return res.status(400).json({
            error: 'INVALID_LOCATION_COORDINATES',
            message: 'Provided location coordinates are invalid.',
          });
        }
      }

      const updateFields = {
        elderId: elder.elderId,
        cycleId: item.cycleId.trim(),
        currentStage: item.currentStage,
        scheduledAt: new Date(item.scheduledAt),
        stageEnteredAt: new Date(item.stageEnteredAt),
        nextEscalationAt: item.nextEscalationAt
          ? new Date(item.nextEscalationAt)
          : null,
        acknowledgedAt: item.acknowledgedAt
          ? new Date(item.acknowledgedAt)
          : null,
        escalatedAt: item.escalatedAt ? new Date(item.escalatedAt) : null,
        history: Array.isArray(item.history)
          ? item.history.map((h) => ({
              fromStage: h.fromStage,
              toStage: h.toStage,
              timestamp: new Date(h.timestamp),
              reason: String(h.reason || 'synced'),
            }))
          : [],
      };
      if (emergencyLocation) {
        updateFields.emergencyLocation = emergencyLocation;
      }

      await CheckInCycle.findOneAndUpdate(
        { elderId: elder.elderId, cycleId: updateFields.cycleId },
        { $set: updateFields },
        { upsert: true, new: true }
      );

      syncedCycleIds.push(updateFields.cycleId);

      if (item.currentStage === 'ACKNOWLEDGED') {
        await revokeActiveStatusLinks({ elderId: elder.elderId });
      }

      if (item.currentStage === 'ESCALATED_EMERGENCY') {
        const now = new Date();
        const canAlert =
          !elder.lastEmergencyAlertAt ||
          now.getTime() - elder.lastEmergencyAlertAt.getTime() >=
            emergencyAlertCooldownMs;

        if (canAlert) {
          elder.lastEmergencyAlertAt = now;
          await elder.save();

          const deliveries = await dispatchEmergencyToContacts({
            elder,
            cycleId: updateFields.cycleId,
            reason: 'elder_device_escalated_emergency',
            emergencyLocation,
          });

          await CaregiverAlert.create({
            elderId: elder.elderId,
            cycleId: updateFields.cycleId,
            type: 'ESCALATED_EMERGENCY',
            message: `Emergency escalation active for cycle ${updateFields.cycleId}.`,
            emergencyLocation,
            deliveries,
            createdAt: now,
          });

          await SecurityAuditLog.create({
            elderId: elder.elderId,
            action: 'EMERGENCY_ALERT_TRIGGERED',
            actorId: elder.elderId,
            actorRole: 'elder',
            summary: `Escalation alert dispatched for cycle ${updateFields.cycleId}.`,
            timestamp: now,
          });
        } else {
          rateLimitedAlertCycleIds.push(updateFields.cycleId);
        }
      }
    }

    return res.status(200).json({
      syncedCycleIds,
      rateLimitedAlertCycleIds,
    });
  })
);

/**
 * Records periodic elder battery/network heartbeat and triggers <15% battery warning.
 */
router.post(
  '/elders/:elderId/heartbeat',
  requireAuth,
  requireElderSelf,
  asyncHandler(async (req, res) => {
    const batteryPercent = Number(req.body?.batteryPercent);
    const isOnline =
      typeof req.body?.isOnline === 'boolean' ? req.body.isOnline : true;
    const recordedAt = req.body?.recordedAt
      ? new Date(req.body.recordedAt)
      : new Date();

    if (
      !Number.isFinite(batteryPercent) ||
      batteryPercent < 0 ||
      batteryPercent > 100
    ) {
      return res.status(400).json({
        error: 'INVALID_BATTERY_PERCENT',
        message: 'batteryPercent must be between 0 and 100.',
      });
    }

    const elder = await Elder.findOne({ elderId: req.params.elderId });
    if (!elder) {
      return res.status(404).json({
        error: 'ELDER_NOT_FOUND',
        message: 'Elder device record not found.',
      });
    }

    if (req.body?.location != null) {
      const latestCycle = await CheckInCycle.findOne({ elderId: elder.elderId })
        .sort({ stageEnteredAt: -1 })
        .lean();
      const inEscalation =
        latestCycle != null &&
        ACTIVE_ESCALATION_STAGES.includes(latestCycle.currentStage);

      if (!elder.locationConsentEnabled || !inEscalation) {
        return res.status(403).json({
          error: 'LOCATION_NOT_PERMITTED_OUTSIDE_ACTIVE_ESCALATION',
          message:
            'Heartbeat cannot carry location unless consent is active during escalation.',
        });
      }
    }

    elder.latestHeartbeat = {
      batteryPercent: Math.round(batteryPercent),
      isOnline,
      recordedAt,
    };
    await elder.save();

    const { lowBatteryThreshold } = getEnv();
    let lowBatteryAlertCreated = false;
    if (batteryPercent < lowBatteryThreshold) {
      const deliveries = await sendFcmToPairedCaregivers({
        elderId: elder.elderId,
        title: '⚠️ تنبيه بطارية طمّني',
        body: `انخفضت بطارية هاتف ${elder.deviceName} إلى ${Math.round(
          batteryPercent
        )}%.`,
        data: {
          type: 'LOW_BATTERY',
          elderId: elder.elderId,
          batteryPercent: String(Math.round(batteryPercent)),
        },
        isEmergency: false,
      });
      await CaregiverAlert.create({
        elderId: elder.elderId,
        type: 'LOW_BATTERY',
        message: `Elder phone battery dropped to ${Math.round(batteryPercent)}%.`,
        deliveries,
        createdAt: new Date(),
      });
      lowBatteryAlertCreated = true;
    }

    return res.status(200).json({
      status: 'ok',
      lowBatteryAlertCreated,
    });
  })
);

/**
 * Lets the Elder device pull schedule, consent, block status, and paired caregivers updated remotely.
 */
router.get(
  '/elders/:elderId/schedule',
  requireAuth,
  requireElderSelf,
  asyncHandler(async (req, res) => {
    const elder = await Elder.findOne({ elderId: req.params.elderId }).lean();
    if (!elder) {
      return res.status(404).json({
        error: 'ELDER_NOT_FOUND',
        message: 'Elder record not found.',
      });
    }
    const caregivers = await Caregiver.find({
      elderId: elder.elderId,
      isVerified: true,
    })
      .sort({ pairedAt: -1 })
      .lean();

    return res.status(200).json({
      elderId: elder.elderId,
      deviceName: elder.deviceName,
      nationalIdMasked: elder.nationalIdMasked || null,
      isBlocked: Boolean(elder.isBlocked),
      blockedReason: elder.blockedReason || '',
      schedule: elder.schedule,
      locationConsentEnabled: Boolean(elder.locationConsentEnabled),
      sosSettings: elder.sosSettings || {
        broadcastToNearby: false,
        sharePhoneWithNearby: false,
        dailySosQuotaMax: 2,
      },
      pairedCaregivers: caregivers.map((c) => ({
        caregiverId: c.caregiverId,
        name: c.name,
        pairedAt: c.pairedAt,
      })),
    });
  })
);

module.exports = router;
