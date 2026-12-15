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

const router = express.Router();

function hashOtp(otpCode) {
  return crypto.createHash('sha256').update(otpCode).digest('hex');
}

function generateSixDigitOtp() {
  return Array.from({ length: 6 }, () => crypto.randomInt(0, 10)).join('');
}

/**
 * Generates a short-lived (10 min), single-use cryptographic OTP/QR token.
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
      otpCode,
      qrPayload: `tameni://pair?elder=${encodeURIComponent(
        elder.elderId
      )}&code=${otpCode}&exp=${expiresAt.toISOString()}`,
      expiresAt: expiresAt.toISOString(),
    });
  })
);

/**
 * Verifies a 6-digit OTP once within 10 minutes and issues a Caregiver JWT.
 */
router.post(
  '/verify',
  asyncHandler(async (req, res) => {
    const elderId =
      typeof req.body?.elderId === 'string' ? req.body.elderId.trim() : '';
    const otpCode =
      typeof req.body?.otpCode === 'string' ? req.body.otpCode.trim() : '';
    const caregiverName =
      typeof req.body?.caregiverName === 'string'
        ? req.body.caregiverName.trim()
        : '';

    if (!elderId || !/^\d{6}$/.test(otpCode) || !caregiverName) {
      return res.status(400).json({
        error: 'INVALID_PAIRING_INPUT',
        message: 'elderId, 6-digit otpCode, and caregiverName are required.',
      });
    }

    const codeHash = hashOtp(otpCode);
    const tokenDoc = await PairingToken.findOne({
      elderId,
      codeHash,
    }).sort({ createdAt: -1 });

    if (!tokenDoc) {
      return res.status(401).json({
        error: 'PAIRING_CODE_INVALID',
        message: 'Invalid pairing code.',
      });
    }

    const now = new Date();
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
      caregiverName,
      isVerified: true,
      token,
    });
  })
);

module.exports = router;
