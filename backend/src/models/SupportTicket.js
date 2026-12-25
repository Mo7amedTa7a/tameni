const mongoose = require('mongoose');

const ticketMessageSchema = new mongoose.Schema(
  {
    senderId: { type: String, required: true },
    senderRole: {
      type: String,
      enum: ['elder', 'caregiver', 'support'],
      required: true,
    },
    body: { type: String, required: true, trim: true, maxlength: 2000 },
    createdAt: { type: Date, required: true, default: () => new Date() },
  },
  { _id: false }
);

const supportTicketSchema = new mongoose.Schema(
  {
    ticketId: { type: String, required: true, unique: true, index: true },
    elderId: { type: String, required: true, index: true },
    createdByActorId: { type: String, required: true },
    typeCode: {
      type: String,
      enum: [
        'alarm_issue',
        'sos_issue',
        'pairing_issue',
        'account_privacy',
        'suggestion',
      ],
      required: true,
    },
    subject: { type: String, required: true, trim: true, maxlength: 160 },
    status: {
      type: String,
      enum: ['new', 'in_progress', 'resolved', 'closed'],
      required: true,
      default: 'new',
    },
    unreadSupportReplies: { type: Number, required: true, default: 0 },
    messages: { type: [ticketMessageSchema], default: () => [] },
    updatedAt: { type: Date, required: true, default: () => new Date() },
    createdAt: { type: Date, required: true, default: () => new Date() },
  },
  { timestamps: false }
);

module.exports = mongoose.model('SupportTicket', supportTicketSchema);
