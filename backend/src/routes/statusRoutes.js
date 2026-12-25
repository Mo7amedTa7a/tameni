const express = require('express');
const CheckInCycle = require('../models/CheckInCycle');
const Elder = require('../models/Elder');
const SosAlert = require('../models/SosAlert');
const { resolveStatusLink } = require('../services/statusLinkService');
const { asyncHandler } = require('../utils/asyncHandler');

const router = express.Router();

function escapeHtml(value) {
  return String(value ?? '')
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;')
    .replaceAll("'", '&#39;');
}

function applyPrivacyHeaders(res) {
  res.setHeader('X-Robots-Tag', 'noindex, nofollow, noarchive');
  res.setHeader('Referrer-Policy', 'no-referrer');
  res.setHeader('Cache-Control', 'no-store, no-cache, must-revalidate');
}

function renderStatusHtml({ title, subtitle, badge, accentColor, detailsHtml }) {
  return `<!DOCTYPE html>
<html lang="ar" dir="rtl">
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1" />
  <meta name="robots" content="noindex, nofollow" />
  <meta name="referrer" content="no-referrer" />
  <title>${escapeHtml(title)} — طمّني</title>
  <style>
    body { font-family: system-ui, -apple-system, sans-serif; background: #FAF8F5; color: #1E242B; margin: 0; padding: 24px; }
    .card { max-width: 560px; margin: 24px auto; background: #FFFFFF; border: 2px solid #E5E0D8; border-radius: 20px; padding: 28px; }
    .badge { display: inline-block; padding: 6px 14px; border-radius: 12px; font-weight: 700; color: #FFFFFF; background: ${accentColor}; margin-bottom: 16px; }
    h1 { font-size: 26px; margin: 0 0 12px; }
    p { font-size: 18px; line-height: 1.6; margin: 8px 0; }
    .btn { display: inline-block; margin-top: 16px; padding: 14px 20px; border-radius: 14px; background: #0F766E; color: #FFFFFF; text-decoration: none; font-weight: 700; font-size: 18px; }
  </style>
</head>
<body>
  <div class="card">
    <span class="badge">${escapeHtml(badge)}</span>
    <h1>${escapeHtml(title)}</h1>
    <p>${escapeHtml(subtitle)}</p>
    ${detailsHtml || ''}
  </div>
</body>
</html>`;
}

const handleStatusPage = asyncHandler(async (req, res) => {
  applyPrivacyHeaders(res);
  const wantsJson =
    req.query.format === 'json' ||
    (req.headers.accept || '').includes('application/json');

  const resolved = await resolveStatusLink(req.params.token);
  if (resolved.status === 'invalid') {
    if (wantsJson) {
      return res.status(404).json({ status: 'invalid' });
    }
    return res
      .status(404)
      .type('html')
      .send(
        renderStatusHtml({
          title: 'الرابط غير صالح',
          subtitle: 'لم يتم العثور على صفحة الحالة المطلوبة.',
          badge: 'غير متاح',
          accentColor: '#D97706',
        })
      );
  }

  if (resolved.status === 'revoked') {
    if (wantsJson) {
      return res.status(200).json({
        status: 'revoked',
        message: 'Check-in confirmed safe; emergency link revoked.',
      });
    }
    return res
      .status(200)
      .type('html')
      .send(
        renderStatusHtml({
          title: 'تم تأكيد السلامة بنجاح',
          subtitle:
            'أكد كبير السن أنه بخير، وتم إغلاق رابط الطوارئ وإخفاء الموقع تلقائياً لحماية الخصوصية.',
          badge: 'آمن ومُغلق',
          accentColor: '#0F766E',
        })
      );
  }

  if (resolved.status === 'expired') {
    if (wantsJson) {
      return res.status(410).json({ status: 'expired' });
    }
    return res
      .status(410)
      .type('html')
      .send(
        renderStatusHtml({
          title: 'انتهت صلاحية رابط الحالة',
          subtitle: 'انتهت المهلة المؤقتة لهذا الرابط لحماية الخصوصية.',
          badge: 'منتهي الصلاحية',
          accentColor: '#D97706',
        })
      );
  }

  const link = resolved.link;
  const elder = await Elder.findOne({ elderId: link.elderId }).lean();
  const lastAck = await CheckInCycle.findOne({
    elderId: link.elderId,
    currentStage: 'ACKNOWLEDGED',
  })
    .sort({ acknowledgedAt: -1 })
    .lean();

  const activeCycle = link.cycleId
    ? await CheckInCycle.findOne({
        elderId: link.elderId,
        cycleId: link.cycleId,
      }).lean()
    : null;

  const activeSos = link.sosId
    ? await SosAlert.findOne({
        elderId: link.elderId,
        sosId: link.sosId,
      }).lean()
    : null;

  const sosCoords =
    activeSos &&
    activeSos.status === 'active' &&
    activeSos.location &&
    Array.isArray(activeSos.location.coordinates) &&
    activeSos.location.coordinates.length === 2
      ? {
          latitude: activeSos.location.coordinates[1],
          longitude: activeSos.location.coordinates[0],
        }
      : null;

  const cycleCoords =
    elder &&
    elder.locationConsentEnabled === true &&
    activeCycle &&
    activeCycle.emergencyLocation &&
    Number.isFinite(activeCycle.emergencyLocation.latitude) &&
    Number.isFinite(activeCycle.emergencyLocation.longitude)
      ? activeCycle.emergencyLocation
      : null;

  const resolvedCoords = sosCoords || cycleCoords;
  const mapsUrl = resolvedCoords
    ? `https://maps.google.com/?q=${resolvedCoords.latitude},${resolvedCoords.longitude}`
    : null;

  const payload = {
    status: 'active',
    kind: link.kind,
    deviceName: elder ? elder.deviceName : 'جهاز كبير السن',
    lastAcknowledgedAt: lastAck ? lastAck.acknowledgedAt : null,
    batteryPercent:
      elder && elder.latestHeartbeat
        ? elder.latestHeartbeat.batteryPercent
        : null,
    isOnline:
      elder && elder.latestHeartbeat ? elder.latestHeartbeat.isOnline : null,
    mapsUrl,
    expiresAt: link.expiresAt,
  };

  if (wantsJson) {
    return res.status(200).json(payload);
  }

  const batteryText =
    payload.batteryPercent != null ? `${payload.batteryPercent}%` : 'غير متوفر';
  const lastAckText = payload.lastAcknowledgedAt
    ? new Date(payload.lastAcknowledgedAt).toISOString()
    : 'لا يوجد تأكيد سابق مسجل';

  const detailsHtml = `
    <p><strong>الجهاز:</strong> ${escapeHtml(payload.deviceName)}</p>
    <p><strong>آخر تأكيد اطمئنان:</strong> ${escapeHtml(lastAckText)}</p>
    <p><strong>نسبة البطارية:</strong> ${escapeHtml(batteryText)}</p>
    ${
      mapsUrl
        ? `<a class="btn" href="${escapeHtml(mapsUrl)}" rel="noopener noreferrer">فتح آخر موقع على خرائط جوجل</a>`
        : '<p>الموقع الجغرافي غير مشارك لعدم تفعيل الموافقة أو عدم توفره.</p>'
    }
  `;

  return res
    .status(200)
    .type('html')
    .send(
      renderStatusHtml({
        title: 'تنبيه طوارئ نشط — طمّني',
        subtitle:
          'لم يتم تأكيد الاطمئنان في الموعد المحدد. يرجى التواصل مع كبير السن والاطمئنان عليه فوراً.',
        badge: link.kind === 'sos' ? 'استغاثة فورية SOS' : 'تصعيد طوارئ',
        accentColor: '#DC2626',
        detailsHtml,
      })
    );
});

router.get('/status/:token', handleStatusPage);
router.get('/api/v1/status/:token', handleStatusPage);

module.exports = router;
