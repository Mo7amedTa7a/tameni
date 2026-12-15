const { getEnv } = require('../config/env');

/**
 * Enforces HTTPS/TLS when REQUIRE_HTTPS=true or NODE_ENV=production.
 */
function httpsEnforcer(req, res, next) {
  const { requireHttps } = getEnv();
  if (!requireHttps) {
    return next();
  }

  const forwardedProto = req.headers['x-forwarded-proto'];
  const isHttps =
    req.secure ||
    (typeof forwardedProto === 'string' &&
      forwardedProto.split(',')[0].trim().toLowerCase() === 'https');

  if (!isHttps) {
    return res.status(403).json({
      error: 'HTTPS_REQUIRED',
      message: 'TLS/HTTPS is strictly required for Tameni API traffic.',
    });
  }

  return next();
}

module.exports = { httpsEnforcer };
