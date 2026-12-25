const mongoose = require('mongoose');

const reportSchema = new mongoose.Schema(
  {
    reporterId: { type: String, required: true },
    reason: { type: String, required: true, maxlength: 300 },
    createdAt: { type: Date, required: true, default: () => new Date() },
  },
  { _id: false }
);

const deliverySchema = new mongoose.Schema(
  {
    channel: { type: String, required: true },
    maskedRecipient: { type: String, required: true },
    status: { type: String, required: true },
    timestamp: { type: Date, required: true, default: () => new Date() },
  },
  { _id: false }
);

const sosAlertSchema = new mongoose.Schema(
  {
    sosId: { type: String, required: true, unique: true, index: true },
    elderId: { type: String, required: true, index: true },
    deviceName: { type: String, required: true, default: 'Elder Device' },
    idempotencyKey: { type: String, default: null },
    status: {
      type: String,
      enum: ['active', 'resolved', 'expired'],
      required: true,
      default: 'active',
      index: true,
    },
    source: {
      type: String,
      enum: ['app', 'widget', 'lock_notification', 'watch'],
      required: true,
      default: 'app',
    },
    broadcastToNearby: { type: Boolean, required: true, default: false },
    sharePhoneWithNearby: { type: Boolean, required: true, default: false },
    contactPhoneForNearby: { type: String, default: null },
    location: {
      type: {
        type: String,
        enum: ['Point'],
      },
      coordinates: {
        type: [Number],
      },
    },
    locationUpdatedAt: { type: Date, default: null },
    statusUrl: { type: String, default: null },
    expiresAt: { type: Date, required: true, index: true },
    resolvedAt: { type: Date, default: null },
    reports: { type: [reportSchema], default: () => [] },
    deliveries: { type: [deliverySchema], default: () => [] },
    createdAt: { type: Date, required: true, default: () => new Date(), index: true },
  },
  { timestamps: false }
);

sosAlertSchema.index({ location: '2dsphere' }, { sparse: true });
sosAlertSchema.index(
  { elderId: 1, idempotencyKey: 1 },
  { unique: true, partialFilterExpression: { idempotencyKey: { $type: 'string' } } }
);

module.exports = mongoose.model('SosAlert', sosAlertSchema);
