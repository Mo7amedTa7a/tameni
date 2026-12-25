const crypto = require('crypto');
const express = require('express');
const { requireAuth } = require('../middleware/auth');
const SecurityAuditLog = require('../models/SecurityAuditLog');
const SupportTicket = require('../models/SupportTicket');
const { asyncHandler } = require('../utils/asyncHandler');

const router = express.Router();

const SUPPORT_TYPES = Object.freeze([
  {
    code: 'alarm_issue',
    labelAr: 'مشكلة في رنين المنبه أو المواعيد',
    labelEn: 'Alarm or Schedule Issue',
  },
  {
    code: 'sos_issue',
    labelAr: 'مشكلة في الاستغاثة أو تنبيهات الطوارئ',
    labelEn: 'SOS or Emergency Alert Issue',
  },
  {
    code: 'pairing_issue',
    labelAr: 'مشكلة في ربط هاتف كبير السن بالعائلة',
    labelEn: 'Family Pairing Issue',
  },
  {
    code: 'account_privacy',
    labelAr: 'الحساب والخصوصية والموقع الجغرافي',
    labelEn: 'Account & Privacy Inquiry',
  },
  {
    code: 'suggestion',
    labelAr: 'اقتراح لتحسين التطبيق',
    labelEn: 'Feature Suggestion',
  },
]);

function requireElderScope(req, res, next) {
  const targetElderId = req.params.elderId;
  if (
    (req.auth.role === 'elder' && req.auth.sub === targetElderId) ||
    (req.auth.role === 'caregiver' && req.auth.elderId === targetElderId)
  ) {
    return next();
  }
  return res.status(403).json({
    error: 'FORBIDDEN_SUPPORT_SCOPE',
    message: 'Not authorized to access support tickets for this elder.',
  });
}

router.get('/support/types', (_req, res) => {
  return res.status(200).json({ types: SUPPORT_TYPES });
});

router.get(
  '/elders/:elderId/support/unread',
  requireAuth,
  requireElderScope,
  asyncHandler(async (req, res) => {
    const tickets = await SupportTicket.find({ elderId: req.params.elderId })
      .select('unreadSupportReplies')
      .lean();
    const unreadCount = tickets.reduce(
      (sum, t) => sum + (t.unreadSupportReplies || 0),
      0
    );
    return res.status(200).json({ unreadCount });
  })
);

router.get(
  '/elders/:elderId/support/tickets',
  requireAuth,
  requireElderScope,
  asyncHandler(async (req, res) => {
    const tickets = await SupportTicket.find({ elderId: req.params.elderId })
      .sort({ updatedAt: -1 })
      .limit(50)
      .lean();
    return res.status(200).json({ tickets });
  })
);

router.get(
  '/elders/:elderId/support/tickets/:ticketId',
  requireAuth,
  requireElderScope,
  asyncHandler(async (req, res) => {
    const ticket = await SupportTicket.findOneAndUpdate(
      {
        elderId: req.params.elderId,
        ticketId: req.params.ticketId,
      },
      { $set: { unreadSupportReplies: 0 } },
      { new: true }
    ).lean();
    if (!ticket) {
      return res.status(404).json({
        error: 'TICKET_NOT_FOUND',
        message: 'Support ticket not found.',
      });
    }
    return res.status(200).json({ ticket });
  })
);

router.post(
  '/elders/:elderId/support/tickets',
  requireAuth,
  requireElderScope,
  asyncHandler(async (req, res) => {
    const typeCode =
      typeof req.body?.typeCode === 'string' ? req.body.typeCode.trim() : '';
    const subject =
      typeof req.body?.subject === 'string' ? req.body.subject.trim() : '';
    const message =
      typeof req.body?.message === 'string' ? req.body.message.trim() : '';

    const validType = SUPPORT_TYPES.some((t) => t.code === typeCode);
    if (!validType || !subject || !message) {
      return res.status(400).json({
        error: 'INVALID_SUPPORT_TICKET',
        message: 'Valid typeCode, subject, and message are required.',
      });
    }

    const pendingNew = await SupportTicket.findOne({
      elderId: req.params.elderId,
      status: 'new',
    }).lean();
    if (pendingNew) {
      return res.status(409).json({
        error: 'OPEN_TICKET_PENDING',
        message:
          'An open ticket is already awaiting support reply. Please reply in the existing ticket.',
        existingTicketId: pendingNew.ticketId,
      });
    }

    const now = new Date();
    const ticket = await SupportTicket.create({
      ticketId: `tkt_${crypto.randomBytes(6).toString('hex')}`,
      elderId: req.params.elderId,
      createdByActorId: req.auth.sub,
      typeCode,
      subject: subject.slice(0, 160),
      status: 'new',
      unreadSupportReplies: 0,
      messages: [
        {
          senderId: req.auth.sub,
          senderRole: req.auth.role,
          body: message.slice(0, 2000),
          createdAt: now,
        },
      ],
      createdAt: now,
      updatedAt: now,
    });

    await SecurityAuditLog.create({
      elderId: req.params.elderId,
      action: 'SUPPORT_TICKET_CREATED',
      actorId: req.auth.sub,
      actorRole: req.auth.role,
      summary: `Support ticket ${ticket.ticketId} (${typeCode}) opened.`,
      timestamp: now,
    });

    return res.status(201).json({ ticket: ticket.toObject() });
  })
);

router.post(
  '/elders/:elderId/support/tickets/:ticketId/messages',
  requireAuth,
  requireElderScope,
  asyncHandler(async (req, res) => {
    const body =
      typeof req.body?.message === 'string' ? req.body.message.trim() : '';
    if (!body) {
      return res.status(400).json({
        error: 'INVALID_MESSAGE',
        message: 'Message body is required.',
      });
    }

    const now = new Date();
    const ticket = await SupportTicket.findOneAndUpdate(
      {
        elderId: req.params.elderId,
        ticketId: req.params.ticketId,
        status: { $ne: 'closed' },
      },
      {
        $push: {
          messages: {
            senderId: req.auth.sub,
            senderRole: req.auth.role,
            body: body.slice(0, 2000),
            createdAt: now,
          },
        },
        $set: { updatedAt: now },
      },
      { new: true }
    ).lean();

    if (!ticket) {
      return res.status(404).json({
        error: 'TICKET_NOT_FOUND_OR_CLOSED',
        message: 'Open support ticket not found.',
      });
    }

    return res.status(200).json({ ticket });
  })
);

module.exports = router;
