const express = require('express');
const { requireAuth } = require('../middleware/auth');
const CaregiverAlert = require('../models/CaregiverAlert');
const CheckInCycle = require('../models/CheckInCycle');
const Elder = require('../models/Elder');
const SecurityAuditLog = require('../models/SecurityAuditLog');
const SosAlert = require('../models/SosAlert');
const SupportTicket = require('../models/SupportTicket');
const { asyncHandler } = require('../utils/asyncHandler');
const { sanitizeToE164 } = require('../utils/phoneSanitizer');

const router = express.Router();

const DAILY_DEEDS = Object.freeze([
  {
    id: 'deed_1',
    titleAr: 'صلة الرحم والاطمئنان',
    bodyAr: 'كلمة طيبة واتصال قصير بمن تحب اليوم يملأ يومك ويومهم بركة وطمأنينة.',
    titleEn: 'Warm Family Connection',
    bodyEn: 'A kind word or short call with loved ones brings peace to your day.',
  },
  {
    id: 'deed_2',
    titleAr: 'شرب الماء والراحة',
    bodyAr: 'تذكّر شرب كوب ماء الآن وأخذ نفس عميق مريح لصحتك وعافيتك.',
    titleEn: 'Hydration & Rest',
    bodyEn: 'Remember to drink a glass of water and take a calm, deep breath.',
  },
  {
    id: 'deed_3',
    titleAr: 'مراجعة الأدوية اليومية',
    bodyAr: 'تأكّد من تناول أدويتك في موعدها المحدد وبإشراف طبيبك.',
    titleEn: 'Daily Medication Check',
    bodyEn: 'Make sure you have taken your scheduled medications on time.',
  },
  {
    id: 'deed_4',
    titleAr: 'الذكر والسكينة',
    bodyAr: 'ألا بذكر الله تطمئن القلوب — حافظ على أذكار الصباح والمساء.',
    titleEn: 'Peace & Gratitude',
    bodyEn: 'Take a quiet moment of gratitude and remembrance today.',
  },
  {
    id: 'deed_5',
    titleAr: 'حركة خفيفة آمنة',
    bodyAr: 'دقائق بسيطة من المشي الخفيف داخل المنزل تنشّط الدورة الدموية.',
    titleEn: 'Gentle Movement',
    bodyEn: 'A few minutes of gentle walking at home keeps your circulation active.',
  },
]);

function requireElderScope(req, res, next) {
  const targetElderId = req.params.elderId;
  if (
    (req.auth.role === 'elder' && req.auth.sub === targetElderId) ||
    (req.auth.role === 'caregiver' && req.auth.elderId === targetElderId)
  ) {
    return next();
  }
  return res.status(403).json({
    error: 'FORBIDDEN_SCOPE',
    message: 'Not authorized to access this elder resource.',
  });
}

router.get('/daily-deeds/random', (_req, res) => {
  const dayIndex = Math.floor(Date.now() / (24 * 3600 * 1000)) % DAILY_DEEDS.length;
  return res.status(200).json({ deed: DAILY_DEEDS[dayIndex] });
});

router.get(
  '/elders/:elderId/notifications',
  requireAuth,
  requireElderScope,
  asyncHandler(async (req, res) => {
    const alerts = await CaregiverAlert.find({ elderId: req.params.elderId })
      .sort({ createdAt: -1 })
      .limit(50)
      .lean();
    const unreadCount = alerts.filter((a) => !a.isRead).length;
    return res.status(200).json({
      notifications: alerts.map((a) => ({
        id: a._id.toString(),
        type: a.type,
        cycleId: a.cycleId,
        message: a.message,
        isRead: Boolean(a.isRead),
        createdAt: a.createdAt,
      })),
      unreadCount,
    });
  })
);

router.post(
  '/elders/:elderId/notifications/mark-read',
  requireAuth,
  requireElderScope,
  asyncHandler(async (req, res) => {
    const result = await CaregiverAlert.updateMany(
      { elderId: req.params.elderId, isRead: { $ne: true } },
      { $set: { isRead: true } }
    );
    return res.status(200).json({ markedCount: result.modifiedCount || 0 });
  })
);

router.get(
  '/elders/:elderId/profile',
  requireAuth,
  requireElderScope,
  asyncHandler(async (req, res) => {
    const elder = await Elder.findOne({ elderId: req.params.elderId }).lean();
    if (!elder) {
      return res.status(404).json({
        error: 'ELDER_NOT_FOUND',
        message: 'Elder record not found.',
      });
    }
    return res.status(200).json({
      elderId: elder.elderId,
      deviceName: elder.deviceName,
      profile: elder.profile || { fullName: '', age: null, gender: '', phone: null },
      biometricLockEnabled: Boolean(elder.biometricLockEnabled),
      locationConsentEnabled: Boolean(elder.locationConsentEnabled),
      sosSettings: elder.sosSettings || {
        broadcastToNearby: false,
        sharePhoneWithNearby: false,
        dailySosQuotaMax: 2,
      },
    });
  })
);

router.put(
  '/elders/:elderId/profile',
  requireAuth,
  requireElderScope,
  asyncHandler(async (req, res) => {
    const elder = await Elder.findOne({ elderId: req.params.elderId });
    if (!elder) {
      return res.status(404).json({
        error: 'ELDER_NOT_FOUND',
        message: 'Elder record not found.',
      });
    }

    if (typeof req.body?.deviceName === 'string' && req.body.deviceName.trim()) {
      elder.deviceName = req.body.deviceName.trim().slice(0, 80);
    }

    const fullName =
      typeof req.body?.fullName === 'string'
        ? req.body.fullName.trim().slice(0, 120)
        : elder.profile?.fullName || '';

    let age = elder.profile?.age ?? null;
    if (req.body?.age !== undefined) {
      if (req.body.age === null || req.body.age === '') {
        age = null;
      } else {
        const parsedAge = Number(req.body.age);
        if (!Number.isInteger(parsedAge) || parsedAge < 1 || parsedAge > 130) {
          return res.status(400).json({
            error: 'INVALID_AGE',
            message: 'Age must be an integer between 1 and 130.',
          });
        }
        age = parsedAge;
      }
    }

    const gender =
      req.body?.gender === 'male' ||
      req.body?.gender === 'female' ||
      req.body?.gender === ''
        ? req.body.gender
        : elder.profile?.gender || '';

    let phone = elder.profile?.phone ?? null;
    if (req.body?.phone !== undefined) {
      if (req.body.phone === null || String(req.body.phone).trim() === '') {
        phone = null;
      } else {
        const sanitized = sanitizeToE164(req.body.phone);
        if (!sanitized) {
          return res.status(400).json({
            error: 'INVALID_E164_PHONE',
            message: 'Phone number must follow valid international E.164 format.',
          });
        }
        phone = sanitized;
      }
    }

    elder.profile = { fullName, age, gender, phone };
    await elder.save();

    await SecurityAuditLog.create({
      elderId: elder.elderId,
      action: 'PROFILE_UPDATED',
      actorId: req.auth.sub,
      actorRole: req.auth.role,
      summary: `Profile updated (deviceName=${elder.deviceName}).`,
      timestamp: new Date(),
    });

    return res.status(200).json({
      elderId: elder.elderId,
      deviceName: elder.deviceName,
      profile: elder.profile,
    });
  })
);

router.get(
  '/elders/:elderId/realtime-status',
  requireAuth,
  requireElderScope,
  asyncHandler(async (req, res) => {
    const elder = await Elder.findOne({ elderId: req.params.elderId }).lean();
    if (!elder) {
      return res.status(404).json({
        error: 'ELDER_NOT_FOUND',
        message: 'Elder record not found.',
      });
    }

    const now = new Date();
    const [latestCycle, activeSos, unreadNotifications, tickets] =
      await Promise.all([
        CheckInCycle.findOne({ elderId: elder.elderId })
          .sort({ stageEnteredAt: -1 })
          .lean(),
        SosAlert.findOne({
          elderId: elder.elderId,
          status: 'active',
          expiresAt: { $gt: now },
        })
          .sort({ createdAt: -1 })
          .lean(),
        CaregiverAlert.countDocuments({
          elderId: elder.elderId,
          isRead: { $ne: true },
        }),
        SupportTicket.find({ elderId: elder.elderId })
          .select('unreadSupportReplies')
          .lean(),
      ]);

    const unreadSupportReplies = tickets.reduce(
      (sum, t) => sum + (t.unreadSupportReplies || 0),
      0
    );

    return res.status(200).json({
      elderId: elder.elderId,
      deviceName: elder.deviceName,
      isBlocked: Boolean(elder.isBlocked),
      blockedReason: elder.blockedReason || '',
      schedule: elder.schedule,
      latestCycle,
      activeSos,
      latestHeartbeat: elder.latestHeartbeat,
      unreadNotifications,
      unreadSupportReplies,
      serverTimeUtc: now.toISOString(),
    });
  })
);

module.exports = router;
