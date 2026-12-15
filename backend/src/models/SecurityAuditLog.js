const mongoose = require('mongoose');

const securityAuditLogSchema = new mongoose.Schema(
  {
    elderId: { type: String, required: true, index: true },
    action: { type: String, required: true },
    actorId: { type: String, required: true },
    actorRole: { type: String, required: true },
    summary: { type: String, required: true },
    timestamp: { type: Date, required: true, default: () => new Date() },
  },
  { timestamps: false }
);

module.exports = mongoose.model('SecurityAuditLog', securityAuditLogSchema);
