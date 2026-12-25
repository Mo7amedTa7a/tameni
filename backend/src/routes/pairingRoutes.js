const crypto = require('crypto');
const express = require('express');
const { getEnv } = require('../config/env');
const { requireAuth } = require('../middleware/auth');
const Caregiver = require('../models/Caregiver');
const Elder = require('../models/Elder');
const PairingToken = require('../models/PairingToken');
const SecurityAuditLog = require('../models/SecurityAuditLog');
const { asyncHandler } = require('../utils/asyncHandler');
const { signToken } = require('../utils/jwt');
const {
  normalizeArabicDigits,
  validateEgyptianNationalId,
} = require('../utils/nationalIdValidator');

const router = express.Router();

function hashOtp(otpCode) {
  return crypto.createHash('sha256').update(otpCode).digest('hex');
}

function generateSixDigitOtp() {
  return Array.from({ length: 6 }, () => crypto.randomInt(0, 10)).join('');
}

function parseQrPayload(rawQr) {
  if (typeof rawQr !== 'string' || !rawQr.includes('tameni://pair')) {
    return null;
  }
  try {
    const parsed = new URL(rawQr.trim());
    return {
      elderId: (parsed.searchParams.get('elder') || '').trim(),
      otpCode: normalizeArabicDigits(parsed.searchParams.get('code') || ''),
    };
  } catch (_) {
    return null;
  }
}

/**
 * Generates a short-lived (10 min), single-use cryptographic OTP/QR token on Elder device.
 */
router.post(
  '/tokens',
  requireAuth,
  asyncHandler(async (req, res) => {
    if (req.auth.role !== 'elder') {
      return res.status(403).json({
        error: 'FORBIDDEN_ELDER_ONLY',
        message: 'Only the elder device can generate pairing codes.',
      });
    }

    const elder = await Elder.findOne({ elderId: req.auth.elderId }).lean();
    if (!elder) {
      return res.status(404).json({
        error: 'ELDER_NOT_FOUND',
        message: 'Elder profile not found.',
      });
    }

    const { pairingOtpExpiryMs } = getEnv();
    const now = new Date();
    const expiresAt = new Date(now.getTime() + pairingOtpExpiryMs);
    const otpCode = generateSixDigitOtp();
    const codeHash = hashOtp(otpCode);

    await PairingToken.create({
      elderId: elder.elderId,
      codeHash,
      expiresAt,
      usedAt: null,
    });

    await SecurityAuditLog.create({
      elderId: elder.elderId,
      action: 'PAIRING_OTP_GENERATED',
      actorId: elder.elderId,
      actorRole: 'elder',
      summary: 'Single-use 10-minute pairing token created.',
      timestamp: now,
    });

    return res.status(201).json({
      elderId: elder.elderId,
      elderDeviceName: elder.deviceName,
      nationalIdMasked: elder.nationalIdMasked || null,
      otpCode,
      qrPayload: `tameni://pair?elder=${encodeURIComponent(
        elder.elderId
      )}&code=${otpCode}&exp=${expiresAt.toISOString()}`,
      expiresAt: expiresAt.toISOString(),
    });
  })
);

/**
 * Returns paired caregivers list for the Elder device.
 */
router.get(
  '/status',
  requireAuth,
  asyncHandler(async (req, res) => {
    const elderId = req.auth.elderId;
    const caregivers = await Caregiver.find({
      elderId,
      isVerified: true,
    })
      .sort({ pairedAt: -1 })
      .lean();
    return res.status(200).json({
      elderId,
      caregivers: caregivers.map((c) => ({
        caregiverId: c.caregiverId,
        name: c.name,
        pairedAt: c.pairedAt,
      })),
    });
  })
);

/**
 * Verifies a 6-digit OTP across two separate devices!
 * Supports:
 * 1) otpCode + caregiverName alone (auto-resolves elderId from active 10-min token)
 * 2) elderNationalId + otpCode + caregiverName
 * 3) qrPayload (`tameni://pair?elder=...&code=...`) + caregiverName
 * 4) elderId + otpCode + caregiverName (backward compatible)
 */
router.post(
  '/verify',
  asyncHandler(async (req, res) => {
    const qrParsed = parseQrPayload(req.body?.qrPayload);
    let elderId =
      (qrParsed && qrParsed.elderId) ||
      (typeof req.body?.elderId === 'string' ? req.body.elderId.trim() : '');
    const otpCode = normalizeArabicDigits(
      (qrParsed && qrParsed.otpCode) ||
        (typeof req.body?.otpCode === 'string' ? req.body.otpCode : '')
    );
    const caregiverName =
      typeof req.body?.caregiverName === 'string'
        ? req.body.caregiverName.trim()
        : '';

    if (!/^\d{6}$/.test(otpCode) || !caregiverName) {
      return res.status(400).json({
        error: 'INVALID_PAIRING_INPUT',
        message: '6-digit otpCode and caregiverName are required.',
      });
    }

    // Optional National ID lookup to narrow/validate target elder
    if (!elderId && typeof req.body?.elderNationalId === 'string' && req.body.elderNationalId.trim()) {
      const nidCheck = validateEgyptianNationalId(req.body.elderNationalId);
      if (!nidCheck.valid) {
        return res.status(400).json({
          error: nidCheck.error,
          message: 'Provided Elder National ID is invalid.',
        });
      }
      const elderByNid = await Elder.findOne({
        nationalIdHash: nidCheck.hash,
      })
        .select('elderId')
        .lean();
      if (!elderByNid) {
        return res.status(404).json({
          error: 'ELDER_NOT_FOUND',
          message: 'No elder account found with this National ID.',
        });
      }
      elderId = elderByNid.elderId;
    }

    const codeHash = hashOtp(otpCode);
    const now = new Date();

    let tokenDoc;
    if (elderId) {
      tokenDoc = await PairingToken.findOne({
        elderId,
        codeHash,
      }).sort({ createdAt: -1 });
    } else {
      // Cross-device OTP lookup: prioritize active unconsumed token, then fall back for accurate 409/410 codes
      tokenDoc =
        (await PairingToken.findOne({
          codeHash,
          usedAt: null,
          expiresAt: { $gt: now },
        }).sort({ createdAt: -1 })) ||
        (await PairingToken.findOne({ codeHash }).sort({ createdAt: -1 }));
    }

    if (!tokenDoc) {
      return res.status(401).json({
        error: 'PAIRING_CODE_INVALID',
        message: 'Invalid pairing code.',
      });
    }

    elderId = tokenDoc.elderId;

    if (tokenDoc.usedAt !== null) {
      return res.status(409).json({
        error: 'PAIRING_CODE_ALREADY_USED',
        message: 'Pairing code has already been used.',
      });
    }

    if (tokenDoc.expiresAt.getTime() <= now.getTime()) {
      return res.status(410).json({
        error: 'PAIRING_CODE_EXPIRED',
        message: 'Pairing code has expired.',
      });
    }

    const caregiverId = `cg_${crypto.randomUUID()}`;
    const consumed = await PairingToken.findOneAndUpdate(
      {
        _id: tokenDoc._id,
        usedAt: null,
        expiresAt: { $gt: now },
      },
      {
        $set: {
          usedAt: now,
          redeemedByCaregiverId: caregiverId,
        },
      },
      { new: true }
    );

    if (!consumed) {
      return res.status(409).json({
        error: 'PAIRING_CODE_ALREADY_USED',
        message: 'Pairing code has already been consumed.',
      });
    }

    const elder = await Elder.findOne({ elderId }).lean();

    await Caregiver.create({
      caregiverId,
      elderId,
      name: caregiverName,
      isVerified: true,
      pairedAt: now,
    });

    await SecurityAuditLog.create({
      elderId,
      action: 'CAREGIVER_PAIRED',
      actorId: caregiverId,
      actorRole: 'caregiver',
      summary: `Caregiver "${caregiverName}" paired securely.`,
      timestamp: now,
    });

    const token = signToken({
      sub: caregiverId,
      role: 'caregiver',
      elderId,
    });

    return res.status(200).json({
      caregiverId,
      elderId,
      elderDeviceName: elder ? elder.deviceName : 'هاتف كبير السن',
      elderNationalIdMasked: elder ? elder.nationalIdMasked || null : null,
      caregiverName,
      isVerified: true,
      token,
    });
  })
);

module.exports = router;
