const Caregiver = require('../models/Caregiver');
const Elder = require('../models/Elder');
const { verifyToken } = require('../utils/jwt');

async function requireAuth(req, res, next) {
  const header = req.headers.authorization;
  if (typeof header !== 'string' || !header.startsWith('Bearer ')) {
    return res.status(401).json({
      error: 'UNAUTHORIZED',
      message: 'Missing Bearer authentication token.',
    });
  }

  const token = header.slice('Bearer '.length).trim();
  try {
    const payload = verifyToken(token);

    if (payload.role === 'elder') {
      const elder = await Elder.findOne({ elderId: payload.elderId })
        .select('tokenVersion')
        .lean();
      if (!elder) {
        return res.status(401).json({
          error: 'ACCOUNT_NOT_FOUND',
          message: 'Account no longer exists.',
        });
      }
      if (
        payload.tv !== undefined &&
        elder.tokenVersion !== undefined &&
        payload.tv !== elder.tokenVersion
      ) {
        return res.status(401).json({
          error: 'TOKEN_REVOKED',
          message: 'Session has been logged out or revoked.',
        });
      }
    } else if (payload.role === 'caregiver') {
      const caregiver = await Caregiver.findOne({
        caregiverId: payload.sub,
        elderId: payload.elderId,
        isVerified: true,
      })
        .select('_id')
        .lean();
      if (!caregiver) {
        return res.status(401).json({
          error: 'TOKEN_REVOKED',
          message: 'Caregiver session has been revoked or unpaired.',
        });
      }
    }

    req.auth = {
      sub: payload.sub,
      role: payload.role,
      elderId: payload.elderId,
    };
    return next();
  } catch (_) {
    return res.status(401).json({
      error: 'INVALID_TOKEN',
      message: 'Authentication token is invalid or expired.',
    });
  }
}

function requireElderSelf(req, res, next) {
  const targetElderId = req.params.elderId;
  if (
    !req.auth ||
    req.auth.role !== 'elder' ||
    req.auth.elderId !== targetElderId
  ) {
    return res.status(403).json({
      error: 'FORBIDDEN_ELDER_SCOPE',
      message: 'Elder token required for this device endpoint.',
    });
  }
  return next();
}

async function requireVerifiedCaregiver(req, res, next) {
  const targetElderId = req.params.elderId;
  if (
    !req.auth ||
    req.auth.role !== 'caregiver' ||
    req.auth.elderId !== targetElderId
  ) {
    return res.status(403).json({
      error: 'FORBIDDEN_CAREGIVER_RBAC',
      message: 'Only verified paired caregivers may access this endpoint.',
    });
  }

  try {
    const caregiver = await Caregiver.findOne({
      caregiverId: req.auth.sub,
      elderId: targetElderId,
      isVerified: true,
    }).lean();

    if (!caregiver) {
      return res.status(403).json({
        error: 'CAREGIVER_NOT_VERIFIED',
        message: 'Caregiver pairing could not be verified.',
      });
    }

    req.caregiver = caregiver;
    return next();
  } catch (err) {
    return next(err);
  }
}

module.exports = {
  requireAuth,
  requireElderSelf,
  requireVerifiedCaregiver,
};
