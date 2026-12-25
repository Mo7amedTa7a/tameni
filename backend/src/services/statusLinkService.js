const crypto = require('crypto');
const { getEnv } = require('../config/env');
const StatusLink = require('../models/StatusLink');

function hashStatusToken(rawToken) {
  return crypto.createHash('sha256').update(String(rawToken)).digest('hex');
}

async function createStatusLink({
  elderId,
  cycleId = null,
  sosId = null,
  kind = 'check_in_escalation',
  ttlHours = 48,
  now = new Date(),
}) {
  const rawToken = crypto.randomBytes(32).toString('hex');
  const tokenHash = hashStatusToken(rawToken);
  const expiresAt = new Date(now.getTime() + ttlHours * 3600 * 1000);

  await StatusLink.create({
    tokenHash,
    elderId,
    cycleId,
    sosId,
    kind,
    expiresAt,
    createdAt: now,
  });

  const { publicBaseUrl } = getEnv();
  return {
    rawToken,
    statusUrl: `${publicBaseUrl}/status/${rawToken}`,
    expiresAt,
  };
}

async function revokeActiveStatusLinks({
  elderId,
  cycleId = null,
  sosId = null,
  now = new Date(),
}) {
  const query = { elderId, revokedAt: null };
  if (cycleId) query.cycleId = cycleId;
  if (sosId) query.sosId = sosId;

  const result = await StatusLink.updateMany(query, {
    $set: { revokedAt: now },
  });
  return result.modifiedCount || 0;
}

async function resolveStatusLink(rawToken, now = new Date()) {
  if (typeof rawToken !== 'string' || !/^[a-f0-9]{64}$/i.test(rawToken)) {
    return { status: 'invalid', link: null };
  }

  const tokenHash = hashStatusToken(rawToken);
  const link = await StatusLink.findOne({ tokenHash }).lean();
  if (!link) {
    return { status: 'invalid', link: null };
  }
  if (link.revokedAt) {
    return { status: 'revoked', link };
  }
  if (now.getTime() >= new Date(link.expiresAt).getTime()) {
    return { status: 'expired', link };
  }
  return { status: 'active', link };
}

module.exports = {
  createStatusLink,
  hashStatusToken,
  resolveStatusLink,
  revokeActiveStatusLinks,
};
