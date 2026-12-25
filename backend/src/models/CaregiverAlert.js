const mongoose = require('mongoose');

const deliverySchema = new mongoose.Schema(
  {
    channel: { type: String, required: true },
    maskedRecipient: { type: String, required: true },
    status: { type: String, required: true },
    timestamp: { type: Date, required: true, default: () => new Date() },
  },
  { _id: false }
);

const caregiverAlertSchema = new mongoose.Schema(
  {
    elderId: { type: String, required: true, index: true },
    cycleId: { type: String, default: null },
    type: {
      type: String,
      enum: [
        'ESCALATED_EMERGENCY',
        'LOW_BATTERY',
        'OFFLINE_WARNING',
        'SOS_EMERGENCY',
        'SOS_RESOLVED',
      ],
      required: true,
    },
    isRead: { type: Boolean, required: true, default: false },
    message: { type: String, required: true },
    emergencyLocation: {
      type: new mongoose.Schema(
        {
          latitude: { type: Number, required: true },
          longitude: { type: Number, required: true },
          capturedAt: { type: Date, required: true },
        },
        { _id: false }
      ),
      default: null,
    },
    deliveries: { type: [deliverySchema], default: () => [] },
    createdAt: { type: Date, required: true, default: () => new Date() },
  },
  { timestamps: false }
);

module.exports = mongoose.model('CaregiverAlert', caregiverAlertSchema);
