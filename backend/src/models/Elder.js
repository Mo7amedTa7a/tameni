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
    reminderStyle: {
      type: String,
      enum: ['full_screen_call', 'notification'],
      required: true,
      default: 'full_screen_call',
    },
    stage2AfterMinutes: { type: Number, required: true, min: 1, default: 2880 },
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

const sosSettingsSchema = new mongoose.Schema(
  {
    broadcastToNearby: { type: Boolean, required: true, default: false },
    sharePhoneWithNearby: { type: Boolean, required: true, default: false },
    dailySosQuotaMax: { type: Number, required: true, min: 1, max: 5, default: 2 },
  },
  { _id: false }
);

const profileSchema = new mongoose.Schema(
  {
    fullName: { type: String, default: '', trim: true, maxlength: 120 },
    age: { type: Number, min: 1, max: 130, default: null },
    gender: {
      type: String,
      enum: ['', 'male', 'female'],
      default: '',
    },
    phone: { type: String, default: null },
  },
  { _id: false }
);

const elderSchema = new mongoose.Schema(
  {
    elderId: { type: String, required: true, unique: true, index: true },
    deviceName: { type: String, required: true, default: 'Elder Device' },
    nationalIdHash: {
      type: String,
      default: null,
    },
    nationalIdMasked: { type: String, default: null },
    passwordHash: { type: String, default: null },
    isBlocked: { type: Boolean, required: true, default: false },
    blockedReason: { type: String, default: '' },
    profile: { type: profileSchema, default: () => ({}) },
    schedule: { type: scheduleSchema, default: () => ({}) },
    sosSettings: { type: sosSettingsSchema, default: () => ({}) },
    locationConsentEnabled: { type: Boolean, required: true, default: false },
    biometricLockEnabled: { type: Boolean, required: true, default: false },
    tokenVersion: { type: Number, required: true, default: 1 },
    latestHeartbeat: { type: heartbeatSchema, default: null },
    lastEmergencyAlertAt: { type: Date, default: null },
  },
  { timestamps: true }
);

elderSchema.index(
  { nationalIdHash: 1 },
  {
    unique: true,
    partialFilterExpression: { nationalIdHash: { $type: 'string' } },
  }
);

module.exports = mongoose.model('Elder', elderSchema);
