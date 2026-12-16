const mongoose = require('mongoose');

const caregiverSchema = new mongoose.Schema(
  {
    caregiverId: { type: String, required: true, unique: true, index: true },
    elderId: { type: String, required: true, index: true },
    name: { type: String, required: true, trim: true },
    isVerified: { type: Boolean, required: true, default: true },
    fcmTokens: { type: [String], default: () => [] },
    pairedAt: { type: Date, required: true, default: () => new Date() },
  },
  { timestamps: true }
);

module.exports = mongoose.model('Caregiver', caregiverSchema);
