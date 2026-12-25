const mongoose = require('mongoose');
const { ALLOWED_STAGES } = require('../config/env');

const transitionRecordSchema = new mongoose.Schema(
  {
    fromStage: { type: String, enum: ALLOWED_STAGES, required: true },
    toStage: { type: String, enum: ALLOWED_STAGES, required: true },
    timestamp: { type: Date, required: true },
    reason: { type: String, required: true },
  },
  { _id: false }
);

const emergencyLocationSchema = new mongoose.Schema(
  {
    latitude: { type: Number, required: true, min: -90, max: 90 },
    longitude: { type: Number, required: true, min: -180, max: 180 },
    capturedAt: { type: Date, required: true },
  },
  { _id: false }
);

const checkInCycleSchema = new mongoose.Schema(
  {
    elderId: { type: String, required: true, index: true },
    cycleId: { type: String, required: true },
    currentStage: { type: String, enum: ALLOWED_STAGES, required: true },
    scheduledAt: { type: Date, required: true },
    stageEnteredAt: { type: Date, required: true },
    nextEscalationAt: { type: Date, default: null },
    acknowledgedAt: { type: Date, default: null },
    escalatedAt: { type: Date, default: null },
    stage2DispatchedAt: { type: Date, default: null },
    emergencyLocation: { type: emergencyLocationSchema, default: null },
    history: { type: [transitionRecordSchema], default: () => [] },
  },
  { timestamps: true }
);

checkInCycleSchema.index({ elderId: 1, cycleId: 1 }, { unique: true });

module.exports = mongoose.model('CheckInCycle', checkInCycleSchema);
