const mongoose = require('mongoose');

const donationReceiptSchema = new mongoose.Schema(
  {
    receiptId: { type: String, required: true, unique: true, index: true },
    elderId: { type: String, required: true, index: true },
    actorId: { type: String, required: true },
    idempotencyKey: { type: String, default: null },
    packageId: { type: String, required: true },
    amountEgp: { type: Number, required: true, min: 1 },
    paymentMethod: {
      type: String,
      enum: ['instapay', 'vodafone_cash', 'store_iap'],
      required: true,
    },
    referenceCode: { type: String, required: true, trim: true, maxlength: 120 },
    note: { type: String, default: '', trim: true, maxlength: 300 },
    status: {
      type: String,
      enum: ['pending_review', 'verified', 'rejected'],
      required: true,
      default: 'pending_review',
    },
    createdAt: { type: Date, required: true, default: () => new Date() },
  },
  { timestamps: false }
);

donationReceiptSchema.index(
  { elderId: 1, idempotencyKey: 1 },
  { unique: true, partialFilterExpression: { idempotencyKey: { $type: 'string' } } }
);

module.exports = mongoose.model('DonationReceipt', donationReceiptSchema);
