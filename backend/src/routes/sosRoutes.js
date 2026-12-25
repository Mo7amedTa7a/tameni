const crypto = require('crypto');
const express = require('express');
const { requireAuth, requireElderSelf } = require('../middleware/auth');
const CaregiverAlert = require('../models/CaregiverAlert');
const Elder = require('../models/Elder');
const SecurityAuditLog = require('../models/SecurityAuditLog');
const SosAlert = require('../models/SosAlert');
const { dispatchEmergencyToContacts } = require('../services/emergencyDispatcher');
const { sendFcmToPairedCaregivers } = require('../services/fcmService');
const {
  createStatusLink,
  revokeActiveStatusLinks,
} = require('../services/statusLinkService');
const { asyncHandler } = require('../utils/asyncHandler');

const router = express.Router();

const SOS_ACTIVE_DURATION_MS = 60 * 60 * 1000; // 1 hour
const ALLOWED_SOURCES = ['app', 'widget', 'lock_notification', 'watch'];

function parseCoordinates(raw) {
  if (!raw || typeof raw !== 'object') return null;
  const lat = Number(raw.latitude);
  const lng = Number(raw.longitude);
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
  return { latitude: lat, longitude: lng };
}

function haversineDistanceMeters(lat1, lon1, lat2, lon2) {
  const toRad = (deg) => (deg * Math.PI) / 180;
  const r = 6371000;
  const dLat = toRad(lat2 - lat1);
  const dLon = toRad(lon2 - lon1);
  const a =
    Math.sin(dLat / 2) * Math.sin(dLat / 2) +
    Math.cos(toRad(lat1)) *
      Math.cos(toRad(lat2)) *
      Math.sin(dLon / 2) *
      Math.sin(dLon / 2);
  return Math.round(2 * r * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a)));
}

function requireElderOrPairedCaregiver(req, res, next) {
  if (!req.auth) {
    return res.status(401).json({
      error: 'UNAUTHORIZED',
      message: 'Authentication required.',
    });
  }
  const targetElderId = req.params.elderId;
  if (req.auth.role === 'elder' && req.auth.sub === targetElderId) {
    return next();
  }
  if (req.auth.role === 'caregiver' && req.auth.elderId === targetElderId) {
    return next();
  }
  return res.status(403).json({
    error: 'FORBIDDEN',
    message: 'Not authorized to access this elder SOS resource.',
  });
}

router.put(
  '/elders/:elderId/sos/broadcast',
  requireAuth,
  requireElderOrPairedCaregiver,
  asyncHandler(async (req, res) => {
    const elder = await Elder.findOne({ elderId: req.params.elderId });
    if (!elder) {
      return res.status(404).json({
        error: 'ELDER_NOT_FOUND',
        message: 'Elder record not found.',
      });
    }

    const broadcastToNearby =
      typeof req.body?.broadcastToNearby === 'boolean'
        ? req.body.broadcastToNearby
        : Boolean(elder.sosSettings?.broadcastToNearby);
    const sharePhoneWithNearby =
      typeof req.body?.sharePhoneWithNearby === 'boolean'
        ? req.body.sharePhoneWithNearby
        : Boolean(elder.sosSettings?.sharePhoneWithNearby);

    elder.sosSettings = {
      broadcastToNearby,
      sharePhoneWithNearby: broadcastToNearby ? sharePhoneWithNearby : false,
      dailySosQuotaMax: elder.sosSettings?.dailySosQuotaMax ?? 2,
    };
    await elder.save();

    await SecurityAuditLog.create({
      elderId: elder.elderId,
      action: 'SOS_BROADCAST_SETTINGS_UPDATED',
      actorId: req.auth.sub,
      actorRole: req.auth.role,
      summary: `Nearby SOS broadcast=${elder.sosSettings.broadcastToNearby}, sharePhone=${elder.sosSettings.sharePhoneWithNearby}.`,
      timestamp: new Date(),
    });

    return res.status(200).json({ sosSettings: elder.sosSettings });
  })
);

router.post(
  '/elders/:elderId/sos',
  requireAuth,
  requireElderSelf,
  asyncHandler(async (req, res) => {
    const elder = await Elder.findOne({ elderId: req.params.elderId });
    if (!elder) {
      return res.status(404).json({
        error: 'ELDER_NOT_FOUND',
        message: 'Elder record not found.',
      });
    }

    const rawIdemKey =
      (typeof req.headers['idempotency-key'] === 'string' &&
        req.headers['idempotency-key'].trim()) ||
      (typeof req.body?.idempotencyKey === 'string' &&
        req.body.idempotencyKey.trim()) ||
      null;

    if (rawIdemKey) {
      const existing = await SosAlert.findOne({
        elderId: elder.elderId,
        idempotencyKey: rawIdemKey,
      }).lean();
      if (existing) {
        return res.status(200).json({
          sos: existing,
          idempotentReplay: true,
        });
      }
    }

    const now = new Date();
    const dayStart = new Date(now.getTime() - 24 * 3600 * 1000);
    const maxQuota = elder.sosSettings?.dailySosQuotaMax ?? 2;
    const usedToday = await SosAlert.countDocuments({
      elderId: elder.elderId,
      createdAt: { $gte: dayStart },
    });

    if (usedToday >= maxQuota) {
      return res.status(429).json({
        error: 'SOS_DAILY_QUOTA_EXCEEDED',
        message: `Daily SOS quota (${maxQuota} per 24h) reached.`,
        usedToday,
        maxQuota,
      });
    }

    const coords = parseCoordinates(req.body?.location);
    const source = ALLOWED_SOURCES.includes(req.body?.source)
      ? req.body.source
      : 'app';
    const broadcastToNearby =
      typeof req.body?.broadcastToNearby === 'boolean'
        ? req.body.broadcastToNearby
        : Boolean(elder.sosSettings?.broadcastToNearby);
    const sharePhoneWithNearby =
      broadcastToNearby &&
      (typeof req.body?.sharePhoneWithNearby === 'boolean'
        ? req.body.sharePhoneWithNearby
        : Boolean(elder.sosSettings?.sharePhoneWithNearby));

    const sosId = `sos_${crypto.randomBytes(8).toString('hex')}`;
    const expiresAt = new Date(now.getTime() + SOS_ACTIVE_DURATION_MS);

    const statusLink = await createStatusLink({
      elderId: elder.elderId,
      sosId,
      kind: 'sos',
      ttlHours: 2,
      now,
    });

    const emergencyLocation = coords
      ? {
          latitude: coords.latitude,
          longitude: coords.longitude,
          capturedAt: now,
        }
      : null;

    const deliveries = await dispatchEmergencyToContacts({
      elder,
      cycleId: null,
      sosId,
      reason: `instant_sos_${source}`,
      emergencyLocation,
      statusUrl: statusLink.statusUrl,
    });

    const sosDoc = await SosAlert.create({
      sosId,
      elderId: elder.elderId,
      deviceName: elder.deviceName,
      idempotencyKey: rawIdemKey,
      status: 'active',
      source,
      broadcastToNearby,
      sharePhoneWithNearby,
      contactPhoneForNearby:
        sharePhoneWithNearby && elder.profile?.phone
          ? elder.profile.phone
          : null,
      ...(coords
        ? {
            location: {
              type: 'Point',
              coordinates: [coords.longitude, coords.latitude],
            },
            locationUpdatedAt: now,
          }
        : {}),
      statusUrl: statusLink.statusUrl,
      expiresAt,
      deliveries,
      createdAt: now,
    });

    await CaregiverAlert.create({
      elderId: elder.elderId,
      cycleId: sosId,
      type: 'SOS_EMERGENCY',
      message: `Instant SOS triggered from ${source} (${elder.deviceName}).`,
      emergencyLocation,
      deliveries,
      createdAt: now,
    });

    await SecurityAuditLog.create({
      elderId: elder.elderId,
      action: 'SOS_TRIGGERED',
      actorId: elder.elderId,
      actorRole: 'elder',
      summary: `SOS ${sosId} triggered via ${source} (nearby=${broadcastToNearby}).`,
      timestamp: now,
    });

    return res.status(201).json({
      sos: sosDoc.toObject(),
      statusUrl: statusLink.statusUrl,
      usedToday: usedToday + 1,
      remainingDailyQuota: Math.max(0, maxQuota - (usedToday + 1)),
    });
  })
);

router.get(
  '/elders/:elderId/sos/active',
  requireAuth,
  requireElderOrPairedCaregiver,
  asyncHandler(async (req, res) => {
    const elder = await Elder.findOne({ elderId: req.params.elderId }).lean();
    if (!elder) {
      return res.status(404).json({
        error: 'ELDER_NOT_FOUND',
        message: 'Elder record not found.',
      });
    }

    const now = new Date();
    await SosAlert.updateMany(
      { elderId: elder.elderId, status: 'active', expiresAt: { $lte: now } },
      { $set: { status: 'expired' } }
    );

    const activeSos = await SosAlert.findOne({
      elderId: elder.elderId,
      status: 'active',
    })
      .sort({ createdAt: -1 })
      .lean();

    const dayStart = new Date(now.getTime() - 24 * 3600 * 1000);
    const maxQuota = elder.sosSettings?.dailySosQuotaMax ?? 2;
    const usedToday = await SosAlert.countDocuments({
      elderId: elder.elderId,
      createdAt: { $gte: dayStart },
    });

    return res.status(200).json({
      activeSos,
      usedToday,
      maxQuota,
      remainingDailyQuota: Math.max(0, maxQuota - usedToday),
      sosSettings: elder.sosSettings || {
        broadcastToNearby: false,
        sharePhoneWithNearby: false,
        dailySosQuotaMax: 2,
      },
    });
  })
);

router.post(
  '/elders/:elderId/sos/:sosId/location',
  requireAuth,
  requireElderSelf,
  asyncHandler(async (req, res) => {
    const coords = parseCoordinates(req.body);
    if (!coords) {
      return res.status(400).json({
        error: 'INVALID_LOCATION_COORDINATES',
        message: 'Valid latitude and longitude are required.',
      });
    }

    const now = new Date();
    const updated = await SosAlert.findOneAndUpdate(
      {
        elderId: req.params.elderId,
        sosId: req.params.sosId,
        status: 'active',
        expiresAt: { $gt: now },
      },
      {
        $set: {
          location: {
            type: 'Point',
            coordinates: [coords.longitude, coords.latitude],
          },
          locationUpdatedAt: now,
        },
      },
      { new: true }
    ).lean();

    if (!updated) {
      return res.status(404).json({
        error: 'ACTIVE_SOS_NOT_FOUND',
        message: 'No active unexpired SOS alert found.',
      });
    }

    return res.status(200).json({ sos: updated });
  })
);

router.post(
  '/elders/:elderId/sos/:sosId/resolve',
  requireAuth,
  requireElderSelf,
  asyncHandler(async (req, res) => {
    const now = new Date();
    const resolved = await SosAlert.findOneAndUpdate(
      {
        elderId: req.params.elderId,
        sosId: req.params.sosId,
        status: 'active',
      },
      { $set: { status: 'resolved', resolvedAt: now } },
      { new: true }
    ).lean();

    if (!resolved) {
      return res.status(404).json({
        error: 'ACTIVE_SOS_NOT_FOUND',
        message: 'Active SOS alert not found.',
      });
    }

    await revokeActiveStatusLinks({
      elderId: req.params.elderId,
      sosId: req.params.sosId,
      now,
    });

    await sendFcmToPairedCaregivers({
      elderId: req.params.elderId,
      title: '✅ تم إنهاء الاستغاثة بأمان — طمّني',
      body: `أكد "${resolved.deviceName}" أنه بخير وتم إغلاق حالة الاستغاثة.`,
      data: {
        type: 'SOS_RESOLVED',
        elderId: req.params.elderId,
        sosId: req.params.sosId,
      },
      isEmergency: false,
    });

    await CaregiverAlert.create({
      elderId: req.params.elderId,
      cycleId: req.params.sosId,
      type: 'SOS_RESOLVED',
      message: `SOS ${req.params.sosId} resolved safely by elder.`,
      createdAt: now,
    });

    await SecurityAuditLog.create({
      elderId: req.params.elderId,
      action: 'SOS_RESOLVED',
      actorId: req.auth.sub,
      actorRole: 'elder',
      summary: `SOS ${req.params.sosId} marked safe and status link revoked.`,
      timestamp: now,
    });

    return res.status(200).json({ sos: resolved, statusLinkRevoked: true });
  })
);

router.get(
  '/sos/nearby',
  requireAuth,
  asyncHandler(async (req, res) => {
    const lat = Number(req.query.lat);
    const lng = Number(req.query.lng);
    const radiusKm = Math.min(25, Math.max(1, Number(req.query.radiusKm || 5)));

    if (
      !Number.isFinite(lat) ||
      !Number.isFinite(lng) ||
      lat < -90 ||
      lat > 90 ||
      lng < -180 ||
      lng > 180
    ) {
      return res.status(400).json({
        error: 'INVALID_COORDINATES',
        message: 'Valid lat and lng query parameters are required.',
      });
    }

    const now = new Date();
    const radiusMeters = radiusKm * 1000;
    const ownElderId =
      req.auth.role === 'elder' ? req.auth.sub : req.auth.elderId;

    const activeNearby = await SosAlert.find({
      status: 'active',
      broadcastToNearby: true,
      expiresAt: { $gt: now },
      elderId: { $ne: ownElderId },
      'location.coordinates.0': { $exists: true },
    })
      .sort({ createdAt: -1 })
      .limit(50)
      .lean();

    const alerts = activeNearby
      .filter((item) => (item.reports || []).length < 3)
      .map((item) => {
        const [itemLng, itemLat] = item.location.coordinates;
        const distanceMeters = haversineDistanceMeters(
          lat,
          lng,
          itemLat,
          itemLng
        );
        return {
          sosId: item.sosId,
          deviceName: item.deviceName,
          latitude: itemLat,
          longitude: itemLng,
          distanceMeters,
          createdAt: item.createdAt,
          expiresAt: item.expiresAt,
          contactPhone:
            item.sharePhoneWithNearby && item.contactPhoneForNearby
              ? item.contactPhoneForNearby
              : null,
          reportCount: (item.reports || []).length,
        };
      })
      .filter((item) => item.distanceMeters <= radiusMeters)
      .sort((a, b) => a.distanceMeters - b.distanceMeters);

    return res.status(200).json({ alerts, radiusKm });
  })
);

router.post(
  '/sos/alerts/:sosId/report',
  requireAuth,
  asyncHandler(async (req, res) => {
    const reason =
      typeof req.body?.reason === 'string' && req.body.reason.trim()
        ? req.body.reason.trim().slice(0, 300)
        : 'suspected_false_alarm';

    const sos = await SosAlert.findOne({ sosId: req.params.sosId });
    if (!sos) {
      return res.status(404).json({
        error: 'SOS_NOT_FOUND',
        message: 'SOS alert not found.',
      });
    }

    const alreadyReported = (sos.reports || []).some(
      (r) => r.reporterId === req.auth.sub
    );
    if (!alreadyReported) {
      sos.reports.push({
        reporterId: req.auth.sub,
        reason,
        createdAt: new Date(),
      });
      await sos.save();
    }

    await SecurityAuditLog.create({
      elderId: sos.elderId,
      action: 'SOS_ABUSE_REPORTED',
      actorId: req.auth.sub,
      actorRole: req.auth.role,
      summary: `Abuse report filed against ${sos.sosId} (count=${sos.reports.length}).`,
      timestamp: new Date(),
    });

    return res.status(200).json({
      reported: true,
      reportCount: sos.reports.length,
      hiddenFromNearby: sos.reports.length >= 3,
    });
  })
);

module.exports = router;
