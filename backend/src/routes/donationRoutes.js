const crypto = require('crypto');
const express = require('express');
const { requireAuth } = require('../middleware/auth');
const DonationReceipt = require('../models/DonationReceipt');
const SecurityAuditLog = require('../models/SecurityAuditLog');
const { asyncHandler } = require('../utils/asyncHandler');

const router = express.Router();

const DONATION_PACKAGES = Object.freeze([
  {
    id: 'support_alerts_50',
    titleAr: 'دعم تنبيهات الطوارئ',
    titleEn: 'Emergency Alerts Support',
    descriptionAr: 'يساعد في تغطية تكلفة الخوادم وإشعارات الطوارئ الشهرية.',
    descriptionEn: 'Helps cover monthly server and emergency notification costs.',
    amountEgp: 50,
  },
  {
    id: 'support_family_150',
    titleAr: 'دعم أسرة كاملة لمدة شهر',
    titleEn: 'Support a Family for a Month',
    descriptionAr: 'يساهم في إبقاء خدمة طمّني مجانية ومستقرة لكبار السن.',
    descriptionEn: 'Helps keep Tameni free and reliable for senior families.',
    amountEgp: 150,
  },
  {
    id: 'support_community_500',
    titleAr: 'دعم استمرارية الخدمة المجتمعية',
    titleEn: 'Community Safety Sustainer',
    descriptionAr: 'يدعم استضافة السيرفر والرسائل والمكالمات الطارئة لعشرات الأسر.',
    descriptionEn: 'Supports hosting and emergency alerts for dozens of families.',
    amountEgp: 500,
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
    error: 'FORBIDDEN_DONATION_SCOPE',
    message: 'Not authorized to access donation records for this elder.',
  });
}

router.get('/packages/donations', (_req, res) => {
  return res.status(200).json({
    packages: DONATION_PACKAGES,
    manualChannels: {
      instapayHandle: (process.env.DONATION_INSTAPAY_HANDLE || 'tameni@instapay').trim(),
      vodafoneCashHint: (
        process.env.DONATION_VODAFONE_HINT || 'متاح عبر التواصل مع الدعم'
      ).trim(),
    },
  });
});

router.get(
  '/elders/:elderId/donations',
  requireAuth,
  requireElderScope,
  asyncHandler(async (req, res) => {
    const receipts = await DonationReceipt.find({ elderId: req.params.elderId })
      .sort({ createdAt: -1 })
      .limit(30)
      .lean();
    return res.status(200).json({ receipts });
  })
);

router.post(
  '/elders/:elderId/donations/manual',
  requireAuth,
  requireElderScope,
  asyncHandler(async (req, res) => {
    const packageId =
      typeof req.body?.packageId === 'string' ? req.body.packageId.trim() : '';
    const paymentMethod =
      typeof req.body?.paymentMethod === 'string'
        ? req.body.paymentMethod.trim()
        : '';
    const referenceCode =
      typeof req.body?.referenceCode === 'string'
        ? req.body.referenceCode.trim()
        : '';
    const note =
      typeof req.body?.note === 'string' ? req.body.note.trim().slice(0, 300) : '';

    const pkg = DONATION_PACKAGES.find((p) => p.id === packageId);
    const validMethod = ['instapay', 'vodafone_cash', 'store_iap'].includes(
      paymentMethod
    );
    if (!pkg || !validMethod || referenceCode.length < 4) {
      return res.status(400).json({
        error: 'INVALID_DONATION_RECEIPT',
        message: 'Valid packageId, paymentMethod, and referenceCode (min 4 chars) are required.',
      });
    }

    const rawIdemKey =
      (typeof req.headers['idempotency-key'] === 'string' &&
        req.headers['idempotency-key'].trim()) ||
      null;

    if (rawIdemKey) {
      const existing = await DonationReceipt.findOne({
        elderId: req.params.elderId,
        idempotencyKey: rawIdemKey,
      }).lean();
      if (existing) {
        return res.status(200).json({ receipt: existing, idempotentReplay: true });
      }
    }

    const now = new Date();
    const receipt = await DonationReceipt.create({
      receiptId: `don_${crypto.randomBytes(6).toString('hex')}`,
      elderId: req.params.elderId,
      actorId: req.auth.sub,
      idempotencyKey: rawIdemKey,
      packageId: pkg.id,
      amountEgp: pkg.amountEgp,
      paymentMethod,
      referenceCode: referenceCode.slice(0, 120),
      note,
      status: 'pending_review',
      createdAt: now,
    });

    await SecurityAuditLog.create({
      elderId: req.params.elderId,
      action: 'DONATION_RECEIPT_SUBMITTED',
      actorId: req.auth.sub,
      actorRole: req.auth.role,
      summary: `Manual support receipt ${receipt.receiptId} (${pkg.amountEgp} EGP via ${paymentMethod}) submitted for review.`,
      timestamp: now,
    });

    return res.status(201).json({ receipt: receipt.toObject() });
  })
);

module.exports = router;
