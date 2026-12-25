const mongoose = require('mongoose');

const slotSchema = new mongoose.Schema(
  {
    hour: { type: Number, required: true, min: 0, max: 23 },
    minute: { type: Number, required: true, min: 0, max: 59 },
  },
  { _id: false }
);

const scheduleSchema = new mongoose.Schema(
  {
    hour: { type: Number, required: true, min: 0, max: 23, default: 9 },
    minute: { type: Number, required: true, min: 0, max: 59, default: 0 },
    slots: {
      type: [slotSchema],
      default: () => [{ hour: 9, minute: 0 }],
    },
    timezoneOffsetMinutes: { type: Number, required: true, default: 120 },
    isEnabled: { type: Boolean, required: true, default: true },
    stage1Minutes: { type: Number, required: true, min: 1, default: 30 },
    stage2Minutes: { type: Number, required: true, min: 1, default: 15 },
    stage3Minutes: { type: Number, required: true, min: 1, default: 15 },
    updatedAt: { type: Date, required: true, default: () => new Date() },
    updatedByActorId: { type: String, required: true, default: 'system' },
  },
  { _id: false }
);

const heartbeatSchema = new mongoose.Schema(
  {
    batteryPercent: { type: Number, min: 0, max: 100 },
    isOnline: { type: Boolean },
    recordedAt: { type: Date },
  },
  { _id: false }
);

const elderSchema = new mongoose.Schema(
  {
    elderId: { type: String, required: true, unique: true, index: true },
    deviceName: { type: String, required: true, default: 'Elder Device' },
    schedule: { type: scheduleSchema, default: () => ({}) },
    locationConsentEnabled: { type: Boolean, required: true, default: false },
    biometricLockEnabled: { type: Boolean, required: true, default: false },
    latestHeartbeat: { type: heartbeatSchema, default: null },
    lastEmergencyAlertAt: { type: Date, default: null },
  },
  { timestamps: true }
);

module.exports = mongoose.model('Elder', elderSchema);
