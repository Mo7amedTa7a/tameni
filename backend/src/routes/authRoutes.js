const crypto = require('crypto');
const express = require('express');
const { requireAuth } = require('../middleware/auth');
const Caregiver = require('../models/Caregiver');
const CaregiverAlert = require('../models/CaregiverAlert');
const CheckInCycle = require('../models/CheckInCycle');
const DonationReceipt = require('../models/DonationReceipt');
const Elder = require('../models/Elder');
const EmergencyContact = require('../models/EmergencyContact');
const PairingToken = require('../models/PairingToken');
const SecurityAuditLog = require('../models/SecurityAuditLog');
const SosAlert = require('../models/SosAlert');
const StatusLink = require('../models/StatusLink');
const SupportTicket = require('../models/SupportTicket');
const { asyncHandler } = require('../utils/asyncHandler');
const { signToken } = require('../utils/jwt');
const {
  hashSecretPin,
  normalizeArabicDigits,
  validateEgyptianNationalId,
  verifySecretPin,
} = require('../utils/nationalIdValidator');
const { sanitizeToE164 } = require('../utils/phoneSanitizer');

const router = express.Router();

/**
 * Registers or refreshes an elder device session and returns a signed Elder JWT.
 */
router.post(
  '/elder/register',
  asyncHandler(async (req, res) => {
    const requestedId =
      typeof req.body?.elderId === 'string' && req.body.elderId.trim()
        ? req.body.elderId.trim()
        : `elder_${crypto.randomUUID()}`;
    const deviceName =
      typeof req.body?.deviceName === 'string' && req.body.deviceName.trim()
        ? req.body.deviceName.trim()
        : 'Elder Device';

    let elder = await Elder.findOne({ elderId: requestedId });
    if (!elder) {
      elder = await Elder.create({
        elderId: requestedId,
        deviceName,
      });
    } else if (deviceName !== elder.deviceName) {
      elder.deviceName = deviceName;
      await elder.save();
    }

    const token = signToken({
      sub: elder.elderId,
      role: 'elder',
      elderId: elder.elderId,
      tokenVersion: elder.tokenVersion ?? 1,
    });

    res.status(201).json({
      elderId: elder.elderId,
      deviceName: elder.deviceName,
      token,
      schedule: elder.schedule,
      nationalIdMasked: elder.nationalIdMasked || null,
      isBlocked: Boolean(elder.isBlocked),
    });
  })
);

/**
 * Registers an Elder/User account securely using Egyptian 14-digit National ID + PIN.
 * National ID is strictly stored as SHA-256 hash + masked last 4 digits (never plaintext).
 */
router.post(
  '/register-national-id',
  asyncHandler(async (req, res) => {
    const fullName =
      typeof req.body?.fullName === 'string' ? req.body.fullName.trim() : '';
    const rawPin = normalizeArabicDigits(String(req.body?.pin || ''));
    const rawPhone = req.body?.phone;
    const requestedElderId =
      typeof req.body?.existingElderId === 'string' &&
      req.body.existingElderId.trim()
        ? req.body.existingElderId.trim()
        : null;

    if (!fullName) {
      return res.status(400).json({
        error: 'FULL_NAME_REQUIRED',
        message: 'Full name is required.',
      });
    }

    if (rawPin.length < 4 || rawPin.length > 32) {
      return res.status(400).json({
        error: 'INVALID_PIN',
        message: 'A secret PIN or password (at least 4 characters) is required.',
      });
    }

    const nidCheck = validateEgyptianNationalId(req.body?.nationalId);
    if (!nidCheck.valid) {
      return res.status(400).json({
        error: nidCheck.error,
        message: 'Valid 14-digit Egyptian National ID is required.',
      });
    }

    let normalizedPhone = null;
    if (rawPhone !== undefined && rawPhone !== null && String(rawPhone).trim() !== '') {
      normalizedPhone = sanitizeToE164(String(rawPhone));
      if (!normalizedPhone) {
        return res.status(400).json({
          error: 'INVALID_E164_PHONE',
          message: 'Phone number must follow valid international E.164 format.',
        });
      }
    }

    const duplicate = await Elder.findOne({
      nationalIdHash: nidCheck.hash,
    }).lean();
    if (duplicate && duplicate.elderId !== requestedElderId) {
      return res.status(409).json({
        error: 'NATIONAL_ID_ALREADY_REGISTERED',
        message: 'An account with this National ID already exists. Please log in.',
      });
    }

    const passwordHash = hashSecretPin(rawPin);
    const deviceName =
      typeof req.body?.deviceName === 'string' && req.body.deviceName.trim()
        ? req.body.deviceName.trim().slice(0, 80)
        : fullName.slice(0, 80);

    let elder = requestedElderId
      ? await Elder.findOne({ elderId: requestedElderId })
      : null;

    if (!elder) {
      elder = await Elder.create({
        elderId: requestedElderId || `elder_${crypto.randomUUID()}`,
        deviceName,
        nationalIdHash: nidCheck.hash,
        nationalIdMasked: nidCheck.masked,
        passwordHash,
        profile: {
          fullName: fullName.slice(0, 120),
          age: nidCheck.age,
          gender: nidCheck.gender,
          phone: normalizedPhone,
        },
      });
    } else {
      elder.deviceName = deviceName;
      elder.nationalIdHash = nidCheck.hash;
      elder.nationalIdMasked = nidCheck.masked;
      elder.passwordHash = passwordHash;
      elder.profile = {
        fullName: fullName.slice(0, 120),
        age: nidCheck.age,
        gender: nidCheck.gender,
        phone: normalizedPhone ?? elder.profile?.phone ?? null,
      };
      await elder.save();
    }

    await SecurityAuditLog.create({
      elderId: elder.elderId,
      action: 'NATIONAL_ID_REGISTERED',
      actorId: elder.elderId,
      actorRole: 'elder',
      summary: `Account registered with Egyptian National ID (${nidCheck.masked}).`,
      timestamp: new Date(),
    });

    const token = signToken({
      sub: elder.elderId,
      role: 'elder',
      elderId: elder.elderId,
      tokenVersion: elder.tokenVersion ?? 1,
    });

    return res.status(201).json({
      elderId: elder.elderId,
      deviceName: elder.deviceName,
      nationalIdMasked: elder.nationalIdMasked,
      profile: elder.profile,
      schedule: elder.schedule,
      isBlocked: Boolean(elder.isBlocked),
      token,
    });
  })
);

/**
 * Logs in an existing user via Egyptian 14-digit National ID + PIN.
 */
router.post(
  '/login-national-id',
  asyncHandler(async (req, res) => {
    const nidCheck = validateEgyptianNationalId(req.body?.nationalId);
    const rawPin = normalizeArabicDigits(String(req.body?.pin || ''));

    if (!nidCheck.valid || !rawPin) {
      return res.status(400).json({
        error: 'INVALID_LOGIN_INPUT',
        message: 'Valid 14-digit National ID and PIN are required.',
      });
    }

    const elder = await Elder.findOne({ nationalIdHash: nidCheck.hash });
    if (!elder || !verifySecretPin(rawPin, elder.passwordHash)) {
      return res.status(401).json({
        error: 'INVALID_CREDENTIALS',
        message: 'National ID or PIN is incorrect.',
      });
    }

    if (elder.isBlocked) {
      return res.status(403).json({
        error: 'ACCOUNT_BLOCKED',
        message: elder.blockedReason || 'This account is currently suspended.',
      });
    }

    const token = signToken({
      sub: elder.elderId,
      role: 'elder',
      elderId: elder.elderId,
      tokenVersion: elder.tokenVersion ?? 1,
    });

    await SecurityAuditLog.create({
      elderId: elder.elderId,
      action: 'NATIONAL_ID_LOGIN',
      actorId: elder.elderId,
      actorRole: 'elder',
      summary: `User signed in using National ID (${elder.nationalIdMasked}).`,
      timestamp: new Date(),
    });

    return res.status(200).json({
      elderId: elder.elderId,
      deviceName: elder.deviceName,
      nationalIdMasked: elder.nationalIdMasked,
      profile: elder.profile,
      schedule: elder.schedule,
      isBlocked: false,
      token,
    });
  })
);

/**
 * Revokes the current session token immediately on the server.
 */
router.post(
  '/logout',
  requireAuth,
  asyncHandler(async (req, res) => {
    if (req.auth.role === 'elder') {
      await Elder.updateOne(
        { elderId: req.auth.elderId },
        { $inc: { tokenVersion: 1 } }
      );
    } else if (req.auth.role === 'caregiver') {
      await Caregiver.updateOne(
        { caregiverId: req.auth.sub, elderId: req.auth.elderId },
        { $set: { isVerified: false } }
      );
    }

    await SecurityAuditLog.create({
      elderId: req.auth.elderId,
      action: 'SESSION_LOGGED_OUT',
      actorId: req.auth.sub,
      actorRole: req.auth.role,
      summary: 'Session token revoked via logout.',
      timestamp: new Date(),
    });

    return res.status(200).json({ loggedOut: true });
  })
);

/**
 * Permanently hard-deletes the elder account and all associated safety records.
 */
router.delete(
  '/account',
  requireAuth,
  asyncHandler(async (req, res) => {
    const elderId = req.auth.elderId;
    await Promise.all([
      Elder.deleteOne({ elderId }),
      Caregiver.deleteMany({ elderId }),
      PairingToken.deleteMany({ elderId }),
      CheckInCycle.deleteMany({ elderId }),
      EmergencyContact.deleteMany({ elderId }),
      CaregiverAlert.deleteMany({ elderId }),
      SosAlert.deleteMany({ elderId }),
      StatusLink.deleteMany({ elderId }),
      SupportTicket.deleteMany({ elderId }),
      DonationReceipt.deleteMany({ elderId }),
      SecurityAuditLog.deleteMany({ elderId }),
    ]);

    return res.status(200).json({ deleted: true, elderId });
  })
);

module.exports = router;
