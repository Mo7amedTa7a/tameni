const mongoose = require('mongoose');

const statusLinkSchema = new mongoose.Schema(
  {
    tokenHash: { type: String, required: true, unique: true, index: true },
    elderId: { type: String, required: true, index: true },
    cycleId: { type: String, default: null },
    sosId: { type: String, default: null },
    kind: {
      type: String,
      enum: ['check_in_escalation', 'sos'],
      required: true,
      default: 'check_in_escalation',
    },
    expiresAt: { type: Date, required: true, index: true },
    revokedAt: { type: Date, default: null },
    createdAt: { type: Date, required: true, default: () => new Date() },
  },
  { timestamps: false }
);

module.exports = mongoose.model('StatusLink', statusLinkSchema);
