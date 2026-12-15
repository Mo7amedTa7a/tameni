const mongoose = require('mongoose');

const pairingTokenSchema = new mongoose.Schema(
  {
    elderId: { type: String, required: true, index: true },
    codeHash: { type: String, required: true },
    expiresAt: { type: Date, required: true },
    usedAt: { type: Date, default: null },
    redeemedByCaregiverId: { type: String, default: null },
  },
  { timestamps: true }
);

// Clean up expired pairing tokens 24h after expiry while allowing deterministic 410 checks.
pairingTokenSchema.index({ expiresAt: 1 }, { expireAfterSeconds: 86400 });

module.exports = mongoose.model('PairingToken', pairingTokenSchema);
