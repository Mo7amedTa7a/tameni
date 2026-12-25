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
