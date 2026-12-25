const { getEnv } = require('../config/env');
const EmergencyContact = require('../models/EmergencyContact');
const SecurityAuditLog = require('../models/SecurityAuditLog');
const { sendFcmToPairedCaregivers } = require('./fcmService');
const { createStatusLink } = require('./statusLinkService');

function escapeXml(str) {
  return String(str)
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;')
    .replaceAll("'", '&apos;');
}

/**
 * Dispatches sequential automated voice calls, SMS, Telegram, and webhook alerts.
 *
 * All delivery and audit records strictly mask recipient phone numbers.
 */
async function dispatchEmergencyToContacts({
  elder,
  cycleId,
  sosId = null,
  reason = 'unacknowledged_escalation',
  emergencyLocation = null,
  statusUrl = null,
  fetchImpl = globalThis.fetch,
  messagingImpl = null,
}) {
  const env = getEnv();
  const contacts = await EmergencyContact.find({ elderId: elder.elderId })
    .sort({ createdAt: 1 })
    .lean();

  const includeLocation =
    elder.locationConsentEnabled === true &&
    emergencyLocation != null &&
    Number.isFinite(emergencyLocation.latitude) &&
    Number.isFinite(emergencyLocation.longitude);

  const mapsLink = includeLocation
    ? `https://maps.google.com/?q=${emergencyLocation.latitude},${emergencyLocation.longitude}`
    : null;

  let resolvedStatusUrl = statusUrl;
  if (!resolvedStatusUrl) {
    try {
      const createdLink = await createStatusLink({
        elderId: elder.elderId,
        cycleId,
        sosId,
        kind: sosId ? 'sos' : 'check_in_escalation',
      });
      resolvedStatusUrl = createdLink.statusUrl;
    } catch (_) {
      resolvedStatusUrl = null;
    }
  }

  const baseMessage =
    `تنبيه طوارئ من تطبيق طمّني: لم يستجب "${elder.deviceName}" لمنبه الاطمئنان (${cycleId || 'فوري'}). يرجى التواصل فوراً.` +
    (resolvedStatusUrl ? ` الحالة: ${resolvedStatusUrl}` : '') +
    (mapsLink ? ` الموقع: ${mapsLink}` : '');

  const deliveries = [];
  const now = new Date();
  const hasTwilio =
    Boolean(env.twilioAccountSid) &&
    Boolean(env.twilioAuthToken) &&
    Boolean(env.twilioFromNumber) &&
    typeof fetchImpl === 'function';

  for (const contact of contacts) {
    if (hasTwilio) {
      const authHeader =
        'Basic ' +
        Buffer.from(`${env.twilioAccountSid}:${env.twilioAuthToken}`).toString(
          'base64'
        );

      const twiml = `<Response><Say language="ar-ARB">${escapeXml(
        `تنبيه طوارئ من تطبيق طمني. لم يستجب ${elder.deviceName} لمنبه الاطمئنان اليومي. يرجى التواصل معه فوراً.`
      )}</Say></Response>`;

      try {
        const callRes = await fetchImpl(
          `https://api.twilio.com/2010-04-01/Accounts/${env.twilioAccountSid}/Calls.json`,
          {
            method: 'POST',
            headers: {
              Authorization: authHeader,
              'Content-Type': 'application/x-www-form-urlencoded',
            },
            body: new URLSearchParams({
              To: contact.e164Phone,
              From: env.twilioFromNumber,
              Twiml: twiml,
            }).toString(),
          }
        );
        deliveries.push({
          channel: 'twilio_voice',
          maskedRecipient: contact.maskedPhone,
          status: callRes.ok ? 'dispatched' : `http_${callRes.status}`,
          timestamp: now,
        });
      } catch (_) {
        deliveries.push({
          channel: 'twilio_voice',
          maskedRecipient: contact.maskedPhone,
          status: 'network_error',
          timestamp: now,
        });
      }

      try {
        const smsRes = await fetchImpl(
          `https://api.twilio.com/2010-04-01/Accounts/${env.twilioAccountSid}/Messages.json`,
          {
            method: 'POST',
            headers: {
              Authorization: authHeader,
              'Content-Type': 'application/x-www-form-urlencoded',
            },
            body: new URLSearchParams({
              To: contact.e164Phone,
              From: env.twilioFromNumber,
              Body: baseMessage,
            }).toString(),
          }
        );
        deliveries.push({
          channel: 'twilio_sms',
          maskedRecipient: contact.maskedPhone,
          status: smsRes.ok ? 'dispatched' : `http_${smsRes.status}`,
          timestamp: now,
        });
      } catch (_) {
        deliveries.push({
          channel: 'twilio_sms',
          maskedRecipient: contact.maskedPhone,
          status: 'network_error',
          timestamp: now,
        });
      }
    } else {
      deliveries.push(
        {
          channel: 'voice_call_simulated',
          maskedRecipient: contact.maskedPhone,
          status: 'simulated',
          timestamp: now,
        },
        {
          channel: 'sms_simulated',
          maskedRecipient: contact.maskedPhone,
          status: 'simulated',
          timestamp: now,
        }
      );
    }
  }

  if (
    env.telegramBotToken &&
    env.telegramChatId &&
    typeof fetchImpl === 'function'
  ) {
    try {
      const tgRes = await fetchImpl(
        `https://api.telegram.org/bot${env.telegramBotToken}/sendMessage`,
        {
          method: 'POST',
          headers: { 'Content-Type': 'application/json' },
          body: JSON.stringify({
            chat_id: env.telegramChatId,
            text: baseMessage,
          }),
        }
      );
      deliveries.push({
        channel: 'telegram_bot',
        maskedRecipient: 'telegram_chat',
        status: tgRes.ok ? 'dispatched' : `http_${tgRes.status}`,
        timestamp: now,
      });
    } catch (_) {
      deliveries.push({
        channel: 'telegram_bot',
        maskedRecipient: 'telegram_chat',
        status: 'network_error',
        timestamp: now,
      });
    }
  }

  // Free Telegram Voice Calls via CallMeBot (works globally including Egypt)
  if (env.callMeBotEnabled && typeof fetchImpl === 'function') {
    const callTargets = contacts.map((contact) => ({
      target: contact.telegramUsername || contact.e164Phone,
      maskedRecipient: contact.maskedPhone,
    }));

    if (callTargets.length === 0 && env.callMeBotDefaultUser) {
      callTargets.push({
        target: env.callMeBotDefaultUser,
        maskedRecipient: 'callmebot_default_user',
      });
    }

    const voiceText =
      `تنبيه طوارئ من تطبيق طمني. لم يستجب ${elder.deviceName} لمنبه الاطمئنان اليومي. يرجى الاطمئنان عليه فوراً.`;

    for (const item of callTargets) {
      const url =
        `https://api.callmebot.com/start.php?` +
        `user=${encodeURIComponent(item.target)}` +
        `&text=${encodeURIComponent(voiceText)}` +
        `&lang=${encodeURIComponent(env.callMeBotVoiceLang)}` +
        `&rpt=2&cc=yes`;
      try {
        const res = await fetchImpl(url, { method: 'GET' });
        const bodyText =
          typeof res.text === 'function' ? await res.text() : '';
        let status = res.ok ? 'dispatched' : `http_${res.status}`;
        if (res.ok && /not authorized|error/i.test(bodyText)) {
          status = 'unauthorized_must_start_callmebot';
          console.warn(
            `CallMeBot authorization missing for ${item.maskedRecipient}: ask user to send /start to @CallMeBot_txtbot on Telegram.`
          );
        }
        deliveries.push({
          channel: 'callmebot_voice',
          maskedRecipient: item.maskedRecipient,
          status,
          timestamp: now,
        });
      } catch (_) {
        deliveries.push({
          channel: 'callmebot_voice',
          maskedRecipient: item.maskedRecipient,
          status: 'network_error',
          timestamp: now,
        });
      }
    }
  }

  if (env.emergencyWebhookUrl && typeof fetchImpl === 'function') {
    try {
      const hookRes = await fetchImpl(env.emergencyWebhookUrl, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
          elderId: elder.elderId,
          deviceName: elder.deviceName,
          cycleId,
          reason,
          mapsLink,
          contacts: contacts.map((c) => ({
            name: c.name,
            relationship: c.relationship,
            maskedPhone: c.maskedPhone,
          })),
          timestamp: now.toISOString(),
        }),
      });
      deliveries.push({
        channel: 'webhook',
        maskedRecipient: 'configured_webhook',
        status: hookRes.ok ? 'dispatched' : `http_${hookRes.status}`,
        timestamp: now,
      });
    } catch (_) {
      deliveries.push({
        channel: 'webhook',
        maskedRecipient: 'configured_webhook',
        status: 'network_error',
        timestamp: now,
      });
    }
  }

  const fcmDeliveries = await sendFcmToPairedCaregivers({
    elderId: elder.elderId,
    title: '🚨 طوارئ طمّني',
    body: baseMessage,
    data: {
      type: sosId ? 'SOS_EMERGENCY' : 'ESCALATED_EMERGENCY',
      elderId: elder.elderId,
      cycleId: String(cycleId || ''),
      ...(sosId ? { sosId: String(sosId) } : {}),
      ...(resolvedStatusUrl ? { statusUrl: resolvedStatusUrl } : {}),
      ...(mapsLink ? { mapsLink } : {}),
    },
    isEmergency: true,
    messagingImpl,
  });
  deliveries.push(...fcmDeliveries);

  const recipientSummary =
    deliveries.length === 0
      ? 'No emergency contacts configured.'
      : deliveries
          .map((d) => `${d.channel}:${d.maskedRecipient}(${d.status})`)
          .join(', ');

  await SecurityAuditLog.create({
    elderId: elder.elderId,
    action: 'EMERGENCY_DISPATCH_EXECUTED',
    actorId: 'emergency_dispatcher',
    actorRole: 'system',
    summary: `Reason=${reason} | Deliveries=[${recipientSummary}]`,
    timestamp: now,
  });

  return deliveries;
}

/**
 * Stage-2 follow-up dispatch: delivers each contact's private personal message
 * after prolonged non-response (`stage2AfterMinutes`) without logging message text.
 */
async function dispatchStage2PersonalMessages({
  elder,
  cycleId,
  fetchImpl = globalThis.fetch,
  messagingImpl = null,
}) {
  const env = getEnv();
  const contacts = await EmergencyContact.find({
    elderId: elder.elderId,
    personalMessage: { $nin: [null, ''] },
  })
    .sort({ createdAt: 1 })
    .lean();

  if (contacts.length === 0) {
    return [];
  }

  const deliveries = [];
  const now = new Date();
  const hasTwilio =
    Boolean(env.twilioAccountSid) &&
    Boolean(env.twilioAuthToken) &&
    Boolean(env.twilioFromNumber) &&
    typeof fetchImpl === 'function';

  for (const contact of contacts) {
    const personalBody = `رسالة شخصية من "${elder.deviceName}" عبر تطبيق طمّني (${contact.name}): ${contact.personalMessage}`;
    if (hasTwilio) {
      const authHeader =
        'Basic ' +
        Buffer.from(`${env.twilioAccountSid}:${env.twilioAuthToken}`).toString(
          'base64'
        );
      try {
        const smsRes = await fetchImpl(
          `https://api.twilio.com/2010-04-01/Accounts/${env.twilioAccountSid}/Messages.json`,
          {
            method: 'POST',
            headers: {
              Authorization: authHeader,
              'Content-Type': 'application/x-www-form-urlencoded',
            },
            body: new URLSearchParams({
              To: contact.e164Phone,
              From: env.twilioFromNumber,
              Body: personalBody,
            }).toString(),
          }
        );
        deliveries.push({
          channel: 'stage2_twilio_sms',
          maskedRecipient: contact.maskedPhone,
          status: smsRes.ok ? 'dispatched' : `http_${smsRes.status}`,
          timestamp: now,
        });
      } catch (_) {
        deliveries.push({
          channel: 'stage2_twilio_sms',
          maskedRecipient: contact.maskedPhone,
          status: 'network_error',
          timestamp: now,
        });
      }
    } else {
      deliveries.push({
        channel: 'stage2_personal_message_simulated',
        maskedRecipient: contact.maskedPhone,
        status: 'simulated',
        timestamp: now,
      });
    }
  }

  const fcmDeliveries = await sendFcmToPairedCaregivers({
    elderId: elder.elderId,
    title: '📩 رسالة المرحلة الثانية — طمّني',
    body: `تم تفعيل إرسال الرسائل الشخصية لجهات اتصال الطوارئ لعدم الاستجابة (${cycleId}).`,
    data: {
      type: 'STAGE_2_PERSONAL_MESSAGE',
      elderId: elder.elderId,
      cycleId: String(cycleId || ''),
    },
    isEmergency: true,
    messagingImpl,
  });
  deliveries.push(...fcmDeliveries);

  await SecurityAuditLog.create({
    elderId: elder.elderId,
    action: 'STAGE_2_PERSONAL_MESSAGES_DISPATCHED',
    actorId: 'server_watchdog',
    actorRole: 'system',
    summary: `Stage-2 personal messages dispatched to ${contacts.length} contact(s) for ${cycleId}.`,
    timestamp: now,
  });

  return deliveries;
}

module.exports = {
  dispatchEmergencyToContacts,
  dispatchStage2PersonalMessages,
};
