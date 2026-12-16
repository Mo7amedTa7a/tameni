const crypto = require('crypto');
const express = require('express');
const { getEnv } = require('../config/env');
const { runWatchdogSweep } = require('../services/serverWatchdog');
const { asyncHandler } = require('../utils/asyncHandler');

const router = express.Router();

function extractCronToken(req) {
  const authHeader = req.headers.authorization;
  if (typeof authHeader === 'string' && authHeader.startsWith('Bearer ')) {
    return authHeader.slice('Bearer '.length).trim();
  }

  const headerSecret = req.headers['x-cron-secret'];
  if (typeof headerSecret === 'string') {
    return headerSecret.trim();
  }

  return '';
}

function isTimingSafeEqual(provided, expected) {
  if (!provided || !expected) {
    return false;
  }
  const providedBuf = Buffer.from(provided, 'utf8');
  const expectedBuf = Buffer.from(expected, 'utf8');
  if (providedBuf.length !== expectedBuf.length) {
    return false;
  }
  return crypto.timingSafeEqual(providedBuf, expectedBuf);
}

const handleWatchdogCron = asyncHandler(async (req, res) => {
  const { cronSecret } = getEnv();
  if (!cronSecret) {
    return res.status(503).json({
      error: 'CRON_SECRET_NOT_CONFIGURED',
      message: 'CRON_SECRET environment variable is not configured.',
    });
  }

  const providedToken = extractCronToken(req);
  if (!isTimingSafeEqual(providedToken, cronSecret)) {
    return res.status(401).json({
      error: 'UNAUTHORIZED_CRON',
      message: 'Invalid or missing cron secret.',
    });
  }

  const { escalatedCycles } = await runWatchdogSweep();
  return res.status(200).json({
    status: 'ok',
    checkedAt: new Date().toISOString(),
    escalatedCount: escalatedCycles.length,
    escalatedCycles,
  });
});

router.get('/watchdog', handleWatchdogCron);
router.post('/watchdog', handleWatchdogCron);

module.exports = router;
