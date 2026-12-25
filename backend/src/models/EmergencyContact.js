const mongoose = require('mongoose');

const emergencyContactSchema = new mongoose.Schema(
  {
    elderId: { type: String, required: true, index: true },
    clientContactId: { type: String, default: null, index: true },
    name: { type: String, required: true, trim: true },
    relationship: { type: String, required: true, trim: true },
    e164Phone: { type: String, required: true },
    maskedPhone: { type: String, required: true },
    telegramUsername: { type: String, default: null },
    personalMessage: { type: String, default: null, maxlength: 500 },
    updatedByActorId: { type: String, required: true },
    updatedAt: { type: Date, required: true, default: () => new Date() },
  },
  { timestamps: true }
);

module.exports = mongoose.model('EmergencyContact', emergencyContactSchema);
