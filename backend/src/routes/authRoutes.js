const crypto = require('crypto');
const express = require('express');
const Elder = require('../models/Elder');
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
    });

    res.status(201).json({
      elderId: elder.elderId,
      deviceName: elder.deviceName,
      token,
      schedule: elder.schedule,
    });
  })
);

module.exports = router;
