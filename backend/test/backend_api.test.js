const { after, before, describe, it } = require('node:test');
const assert = require('node:assert/strict');
const mongoose = require('mongoose');
const request = require('supertest');

const { connectDatabase, disconnectDatabase } = require('../src/config/db');
const { createApp } = require('../src/app');
const CaregiverAlert = require('../src/models/CaregiverAlert');
const PairingToken = require('../src/models/PairingToken');
const { runWatchdogSweep } = require('../src/services/serverWatchdog');

const TEST_MONGO_URI = 'mongodb://127.0.0.1:27017/tameni_integration_test';

describe('Tameni Express + MongoDB Security & Sync API', () => {
  let app;

  before(async () => {
    process.env.NODE_ENV = 'test';
    process.env.JWT_SECRET = 'tameni-integration-test-secret-32chars';
    process.env.REQUIRE_HTTPS = 'false';
    await connectDatabase(TEST_MONGO_URI);
    await mongoose.connection.dropDatabase();
    app = createApp();
  });

  after(async () => {
    await mongoose.connection.dropDatabase();
    await disconnectDatabase();
  });

  it('enforces HTTPS when REQUIRE_HTTPS=true and allows X-Forwarded-Proto: https', async () => {
    process.env.REQUIRE_HTTPS = 'true';
    try {
      const blocked = await request(app).get('/api/v1/health');
      assert.equal(blocked.status, 403);
      assert.equal(blocked.body.error, 'HTTPS_REQUIRED');

      const allowed = await request(app)
        .get('/api/v1/health')
        .set('X-Forwarded-Proto', 'https');
      assert.equal(allowed.status, 200);
      assert.equal(allowed.body.status, 'ok');
    } finally {
      process.env.REQUIRE_HTTPS = 'false';
    }
  });

  it('enforces cryptographic 6-digit OTP (hashed in DB, single-use, 10m expiry) & strict RBAC', async () => {
    const regRes = await request(app)
      .post('/api/v1/auth/elder/register')
      .send({ deviceName: 'هاتف الوالد' });
    assert.equal(regRes.status, 201);
    const { elderId, token: elderToken } = regRes.body;
    assert.ok(elderId);
    assert.ok(elderToken);

    // Elder generates 6-digit OTP
    const tokenRes = await request(app)
      .post('/api/v1/pairing/tokens')
      .set('Authorization', `Bearer ${elderToken}`);
    assert.equal(tokenRes.status, 201);
    const { otpCode } = tokenRes.body;
    assert.match(otpCode, /^\d{6}$/);

    // Stored token in MongoDB must be SHA-256 hash, never plaintext OTP
    const storedToken = await PairingToken.findOne({ elderId }).lean();
    assert.ok(storedToken);
    assert.notEqual(storedToken.codeHash, otpCode);
    assert.equal(storedToken.codeHash.length, 64);

    // Wrong OTP -> 401
    const wrongOtp = otpCode === '000000' ? '111111' : '000000';
    const wrongRes = await request(app).post('/api/v1/pairing/verify').send({
      elderId,
      otpCode: wrongOtp,
      caregiverName: 'أحمد',
    });
    assert.equal(wrongRes.status, 401);

    // Valid OTP -> 200 + Caregiver JWT
    const verifyRes = await request(app).post('/api/v1/pairing/verify').send({
      elderId,
      otpCode,
      caregiverName: 'أحمد',
    });
    assert.equal(verifyRes.status, 200);
    assert.equal(verifyRes.body.isVerified, true);
    const caregiverToken = verifyRes.body.token;
    assert.ok(caregiverToken);

    // Single-use replay -> 409
    const replayRes = await request(app).post('/api/v1/pairing/verify').send({
      elderId,
      otpCode,
      caregiverName: 'أحمد',
    });
    assert.equal(replayRes.status, 409);

    // Expired OTP -> 410
    const tokenRes2 = await request(app)
      .post('/api/v1/pairing/tokens')
      .set('Authorization', `Bearer ${elderToken}`);
    assert.equal(tokenRes2.status, 201);
    await PairingToken.updateMany(
      { elderId, usedAt: null },
      { $set: { expiresAt: new Date(Date.now() - 1000) } }
    );
    const expiredRes = await request(app).post('/api/v1/pairing/verify').send({
      elderId,
      otpCode: tokenRes2.body.otpCode,
      caregiverName: 'سارة',
    });
    assert.equal(expiredRes.status, 410);

    // RBAC: Elder token cannot mutate caregiver schedule or contacts
    const forbiddenSchedule = await request(app)
      .put(`/api/v1/elders/${elderId}/schedule`)
      .set('Authorization', `Bearer ${elderToken}`)
      .send({ hour: 10, minute: 0 });
    assert.equal(forbiddenSchedule.status, 403);

    // Verified Caregiver can update schedule & add E.164 contact with masked audit trail
    const scheduleRes = await request(app)
      .put(`/api/v1/elders/${elderId}/schedule`)
      .set('Authorization', `Bearer ${caregiverToken}`)
      .send({ hour: 10, minute: 30, stage1Minutes: 25 });
    assert.equal(scheduleRes.status, 200);
    assert.equal(scheduleRes.body.schedule.hour, 10);

    const badContactRes = await request(app)
      .post(`/api/v1/elders/${elderId}/emergency-contacts`)
      .set('Authorization', `Bearer ${caregiverToken}`)
      .send({ name: 'عمر', relationship: 'الابن', phone: '01012345678' });
    assert.equal(badContactRes.status, 400);

    const goodContactRes = await request(app)
      .post(`/api/v1/elders/${elderId}/emergency-contacts`)
      .set('Authorization', `Bearer ${caregiverToken}`)
      .send({
        name: 'عمر',
        relationship: 'الابن',
        phone: '0020 101-234-5678',
      });
    assert.equal(goodContactRes.status, 201);
    assert.equal(goodContactRes.body.e164Phone, '+201012345678');
    assert.equal(goodContactRes.body.maskedPhone, '+20******5678');

    const auditRes = await request(app)
      .get(`/api/v1/elders/${elderId}/audit-logs`)
      .set('Authorization', `Bearer ${caregiverToken}`);
    assert.equal(auditRes.status, 200);
    const contactAudit = auditRes.body.logs.find(
      (l) => l.action === 'EMERGENCY_CONTACT_ADDED'
    );
    assert.ok(contactAudit);
    assert.ok(contactAudit.summary.includes('+20******5678'));
    assert.ok(!contactAudit.summary.includes('+201012345678'));
  });

  it('enforces offline check-in sync, privacy location guard, <15% battery alert, and 5m alert rate limit', async () => {
    const regRes = await request(app)
      .post('/api/v1/auth/elder/register')
      .send({ deviceName: 'جهاز الأم' });
    const { elderId, token: elderToken } = regRes.body;

    const otpRes = await request(app)
      .post('/api/v1/pairing/tokens')
      .set('Authorization', `Bearer ${elderToken}`);
    const pairRes = await request(app).post('/api/v1/pairing/verify').send({
      elderId,
      otpCode: otpRes.body.otpCode,
      caregiverName: 'ليلى',
    });
    const caregiverToken = pairRes.body.token;

    // 1. Disallow location during ACKNOWLEDGED or without consent (403)
    const deniedLocRes = await request(app)
      .post(`/api/v1/elders/${elderId}/check-ins/sync`)
      .set('Authorization', `Bearer ${elderToken}`)
      .send({
        cycles: [
          {
            cycleId: 'cycle-2026-12-15',
            currentStage: 'ACKNOWLEDGED',
            scheduledAt: '2026-12-15T09:00:00.000Z',
            stageEnteredAt: '2026-12-15T09:05:00.000Z',
            acknowledgedAt: '2026-12-15T09:05:00.000Z',
            location: { latitude: 30.0444, longitude: 31.2357 },
          },
        ],
      });
    assert.equal(deniedLocRes.status, 403);
    assert.equal(
      deniedLocRes.body.error,
      'LOCATION_NOT_PERMITTED_OUTSIDE_ACTIVE_ESCALATION'
    );

    // 2. Sync offline ACKNOWLEDGED cycle without location -> 200
    const ackSyncRes = await request(app)
      .post(`/api/v1/elders/${elderId}/check-ins/sync`)
      .set('Authorization', `Bearer ${elderToken}`)
      .send({
        cycles: [
          {
            cycleId: 'cycle-2026-12-15',
            currentStage: 'ACKNOWLEDGED',
            scheduledAt: '2026-12-15T09:00:00.000Z',
            stageEnteredAt: '2026-12-15T09:05:00.000Z',
            acknowledgedAt: '2026-12-15T09:05:00.000Z',
          },
        ],
      });
    assert.equal(ackSyncRes.status, 200);
    assert.deepEqual(ackSyncRes.body.syncedCycleIds, ['cycle-2026-12-15']);

    // 3. Enable explicit location consent and sync STAGE_3_URGENT with location -> 200
    const consentRes = await request(app)
      .put(`/api/v1/elders/${elderId}/privacy/location-consent`)
      .set('Authorization', `Bearer ${caregiverToken}`)
      .send({ enabled: true });
    assert.equal(consentRes.status, 200);

    const urgentSyncRes = await request(app)
      .post(`/api/v1/elders/${elderId}/check-ins/sync`)
      .set('Authorization', `Bearer ${elderToken}`)
      .send({
        cycles: [
          {
            cycleId: 'cycle-2026-12-16',
            currentStage: 'STAGE_3_URGENT',
            scheduledAt: '2026-12-16T09:00:00.000Z',
            stageEnteredAt: '2026-12-16T09:45:00.000Z',
            location: { latitude: 30.0444, longitude: 31.2357 },
          },
        ],
      });
    assert.equal(urgentSyncRes.status, 200);

    // 4. Low-battery heartbeat (<15%) creates LOW_BATTERY alert
    const hbRes = await request(app)
      .post(`/api/v1/elders/${elderId}/heartbeat`)
      .set('Authorization', `Bearer ${elderToken}`)
      .send({ batteryPercent: 11, isOnline: true });
    assert.equal(hbRes.status, 200);
    assert.equal(hbRes.body.lowBatteryAlertCreated, true);

    // 5. Emergency alert rate limiter allows first trigger (201), blocks repeat within 5m (429)
    const alert1 = await request(app)
      .post(`/api/v1/elders/${elderId}/alerts/emergency`)
      .set('Authorization', `Bearer ${caregiverToken}`)
      .send({ cycleId: 'cycle-2026-12-16' });
    assert.equal(alert1.status, 201);

    const alert2 = await request(app)
      .post(`/api/v1/elders/${elderId}/alerts/emergency`)
      .set('Authorization', `Bearer ${caregiverToken}`)
      .send({ cycleId: 'cycle-2026-12-16' });
    assert.equal(alert2.status, 429);
    assert.equal(alert2.body.error, 'EMERGENCY_ALERT_RATE_LIMITED');

    // 6. Caregiver dashboard returns synced cycles, heartbeat, and alerts
    const dashRes = await request(app)
      .get(`/api/v1/elders/${elderId}/dashboard`)
      .set('Authorization', `Bearer ${caregiverToken}`);
    assert.equal(dashRes.status, 200);
    assert.equal(dashRes.body.latestHeartbeat.batteryPercent, 11);
    assert.ok(
      dashRes.body.recentAlerts.some((a) => a.type === 'LOW_BATTERY')
    );
    assert.ok(
      dashRes.body.recentAlerts.some((a) => a.type === 'ESCALATED_EMERGENCY')
    );
  });

  it('validates multi-slot non-overlapping schedules and triggers automated emergency calls/SMS/Telegram via Watchdog', async () => {
    const regRes = await request(app)
      .post('/api/v1/auth/elder/register')
      .send({ deviceName: 'هاتف الجد' });
    const { elderId, token: elderToken } = regRes.body;

    const otpRes = await request(app)
      .post('/api/v1/pairing/tokens')
      .set('Authorization', `Bearer ${elderToken}`);
    const pairRes = await request(app).post('/api/v1/pairing/verify').send({
      elderId,
      otpCode: otpRes.body.otpCode,
      caregiverName: 'خالد',
    });
    const caregiverToken = pairRes.body.token;

    // 1. Overlapping slots (09:00 and 09:30 with 60+15m min gap) -> 400
    const overlapRes = await request(app)
      .put(`/api/v1/elders/${elderId}/schedule`)
      .set('Authorization', `Bearer ${caregiverToken}`)
      .send({
        slots: [
          { hour: 9, minute: 0 },
          { hour: 9, minute: 30 },
        ],
      });
    assert.equal(overlapRes.status, 400);
    assert.equal(overlapRes.body.error, 'SCHEDULE_SLOTS_OVERLAP');

    // 2. Valid 3-times-daily interval schedule (09:00, 15:00, 21:00) -> 200
    const multiRes = await request(app)
      .put(`/api/v1/elders/${elderId}/schedule`)
      .set('Authorization', `Bearer ${caregiverToken}`)
      .send({
        timezoneOffsetMinutes: 120,
        slots: [
          { hour: 21, minute: 0 },
          { hour: 9, minute: 0 },
          { hour: 15, minute: 0 },
        ],
      });
    assert.equal(multiRes.status, 200);
    assert.equal(multiRes.body.schedule.slots.length, 3);
    assert.equal(multiRes.body.schedule.slots[0].hour, 9);
    assert.equal(multiRes.body.schedule.slots[1].hour, 15);
    assert.equal(multiRes.body.schedule.slots[2].hour, 21);

    // 3. Add E.164 emergency contact
    const contactRes = await request(app)
      .post(`/api/v1/elders/${elderId}/emergency-contacts`)
      .set('Authorization', `Bearer ${caregiverToken}`)
      .send({
        name: 'خالد',
        relationship: 'الابن',
        phone: '+201012345678',
      });
    assert.equal(contactRes.status, 201);

    // 4. Configure Twilio + Telegram in env and run Watchdog after 09:00 local (07:00 UTC) + 62m
    process.env.TWILIO_ACCOUNT_SID = 'ACtest123';
    process.env.TWILIO_AUTH_TOKEN = 'authsecret';
    process.env.TWILIO_FROM_NUMBER = '+15550001111';
    process.env.TELEGRAM_BOT_TOKEN = 'bot-test-token';
    process.env.TELEGRAM_CHAT_ID = '998877';

    const interceptedCalls = [];
    const fakeFetch = async (url, options) => {
      interceptedCalls.push({ url, body: options.body });
      return { ok: true, status: 201 };
    };

    try {
      const overdueNow = new Date('2026-12-16T08:05:00.000Z'); // 10:05 local (65m past 09:00)
      const sweep1 = await runWatchdogSweep({
        now: overdueNow,
        fetchImpl: fakeFetch,
      });

      assert.ok(
        sweep1.escalatedCycles.some(
          (c) => c.elderId === elderId && c.cycleId === 'cycle-2026-12-16-0900'
        )
      );
      assert.ok(
        interceptedCalls.some(
          (c) =>
            c.url.includes('/Calls.json') &&
            c.body.includes('%2B201012345678') &&
            c.body.includes('ar-ARB')
        )
      );
      assert.ok(
        interceptedCalls.some(
          (c) =>
            c.url.includes('/Messages.json') && c.body.includes('%2B201012345678')
        )
      );
      assert.ok(
        interceptedCalls.some((c) => c.url.includes('api.telegram.org'))
      );

      const alert = await CaregiverAlert.findOne({
        elderId,
        cycleId: 'cycle-2026-12-16-0900',
      }).lean();
      assert.ok(alert);
      assert.ok(
        alert.deliveries.some(
          (d) => d.channel === 'twilio_voice' && d.maskedRecipient === '+20******5678'
        )
      );

      // Second immediate sweep must NOT dispatch duplicate calls
      const countBeforeSecondSweep = interceptedCalls.length;
      const sweep2 = await runWatchdogSweep({
        now: new Date('2026-12-16T08:06:00.000Z'),
        fetchImpl: fakeFetch,
      });
      assert.equal(sweep2.escalatedCycles.length, 0);
      assert.equal(interceptedCalls.length, countBeforeSecondSweep);
    } finally {
      delete process.env.TWILIO_ACCOUNT_SID;
      delete process.env.TWILIO_AUTH_TOKEN;
      delete process.env.TWILIO_FROM_NUMBER;
      delete process.env.TELEGRAM_BOT_TOKEN;
      delete process.env.TELEGRAM_CHAT_ID;
    }
  });

  it('dispatches free Arabic Telegram voice calls via CallMeBot using @username or E.164 phone', async () => {
    const regRes = await request(app)
      .post('/api/v1/auth/elder/register')
      .send({ deviceName: 'هاتف الوالد' });
    const { elderId, token: elderToken } = regRes.body;

    const otpRes = await request(app)
      .post('/api/v1/pairing/tokens')
      .set('Authorization', `Bearer ${elderToken}`);
    const pairRes = await request(app).post('/api/v1/pairing/verify').send({
      elderId,
      otpCode: otpRes.body.otpCode,
      caregiverName: 'محمد',
    });
    const caregiverToken = pairRes.body.token;

    // Add 2 contacts: one with @telegramUsername and one with E.164 phone only
    const c1 = await request(app)
      .post(`/api/v1/elders/${elderId}/emergency-contacts`)
      .set('Authorization', `Bearer ${caregiverToken}`)
      .send({
        clientContactId: 'ec_local_1',
        name: 'محمد',
        relationship: 'الابن',
        phone: '+201012345678',
        telegramUsername: 'Mo7amedTa7a',
      });
    assert.equal(c1.status, 201);
    assert.equal(c1.body.telegramUsername, '@Mo7amedTa7a');

    const c2 = await request(app)
      .post(`/api/v1/elders/${elderId}/emergency-contacts`)
      .set('Authorization', `Bearer ${caregiverToken}`)
      .send({
        clientContactId: 'ec_local_2',
        name: 'أحمد',
        relationship: 'الابن',
        phone: '+201122334455',
      });
    assert.equal(c2.status, 201);

    process.env.CALLMEBOT_ENABLED = 'true';
    const calledUrls = [];
    const fakeFetch = async (url) => {
      calledUrls.push(url);
      if (url.includes('Mo7amedTa7a')) {
        return { ok: true, status: 200, text: async () => 'Call queued' };
      }
      return {
        ok: true,
        status: 200,
        text: async () => 'User is not authorized yet',
      };
    };

    try {
      const { dispatchEmergencyToContacts } = require('../src/services/emergencyDispatcher');
      const Elder = require('../src/models/Elder');
      const elder = await Elder.findOne({ elderId }).lean();
      const deliveries = await dispatchEmergencyToContacts({
        elder,
        cycleId: 'cycle-callmebot-test',
        reason: 'test_callmebot',
        fetchImpl: fakeFetch,
      });

      assert.ok(
        calledUrls.some(
          (u) =>
            u.startsWith('https://api.callmebot.com/start.php?') &&
            u.includes('user=%40Mo7amedTa7a') &&
            u.includes('lang=ar-XA-Standard-B') &&
            u.includes('rpt=2') &&
            u.includes('cc=yes')
        )
      );
      assert.ok(
        calledUrls.some((u) => u.includes('user=%2B201122334455'))
      );
      assert.ok(
        deliveries.some(
          (d) =>
            d.channel === 'callmebot_voice' &&
            d.maskedRecipient === '+20******5678' &&
            d.status === 'dispatched'
        )
      );
      assert.ok(
        deliveries.some(
          (d) =>
            d.channel === 'callmebot_voice' &&
            d.maskedRecipient === '+20******4455' &&
            d.status === 'unauthorized_must_start_callmebot'
        )
      );
    } finally {
      delete process.env.CALLMEBOT_ENABLED;
    }
  });

  it('registers caregiver FCM tokens with RBAC and sends high-priority FCM push on emergency', async () => {
    const regRes = await request(app)
      .post('/api/v1/auth/elder/register')
      .send({ deviceName: 'جهاز الأم' });
    const { elderId, token: elderToken } = regRes.body;

    const otpRes = await request(app)
      .post('/api/v1/pairing/tokens')
      .set('Authorization', `Bearer ${elderToken}`);
    const pairRes = await request(app).post('/api/v1/pairing/verify').send({
      elderId,
      otpCode: otpRes.body.otpCode,
      caregiverName: 'سارة',
    });
    const caregiverToken = pairRes.body.token;

    // Elder token cannot register caregiver FCM token
    const forbiddenFcm = await request(app)
      .put(`/api/v1/elders/${elderId}/caregivers/fcm-token`)
      .set('Authorization', `Bearer ${elderToken}`)
      .send({ fcmToken: 'fcm_token_example_1234567890' });
    assert.equal(forbiddenFcm.status, 403);

    // Verified caregiver registers FCM token
    const fcmReg = await request(app)
      .put(`/api/v1/elders/${elderId}/caregivers/fcm-token`)
      .set('Authorization', `Bearer ${caregiverToken}`)
      .send({ fcmToken: 'fcm_device_token_abc123456' });
    assert.equal(fcmReg.status, 200);
    assert.equal(fcmReg.body.registered, true);
    assert.equal(fcmReg.body.tokenCount, 1);

    // Audit log masks the token
    const auditRes = await request(app)
      .get(`/api/v1/elders/${elderId}/audit-logs`)
      .set('Authorization', `Bearer ${caregiverToken}`);
    const fcmAudit = auditRes.body.logs.find(
      (l) => l.action === 'CAREGIVER_FCM_TOKEN_REGISTERED'
    );
    assert.ok(fcmAudit);
    assert.ok(fcmAudit.summary.includes('fcm_***123456'));
    assert.ok(!fcmAudit.summary.includes('fcm_device_token_abc123456'));

    // Dispatch emergency with injected FCM messaging spy
    const sentMessages = [];
    const messagingSpy = {
      send: async (msg) => {
        sentMessages.push(msg);
        return 'projects/tameni/messages/1';
      },
    };

    const { dispatchEmergencyToContacts } = require('../src/services/emergencyDispatcher');
    const Elder = require('../src/models/Elder');
    const elder = await Elder.findOne({ elderId }).lean();
    const deliveries = await dispatchEmergencyToContacts({
      elder,
      cycleId: 'cycle-fcm-test',
      reason: 'fcm_push_test',
      messagingImpl: messagingSpy,
    });

    assert.equal(sentMessages.length, 1);
    assert.equal(sentMessages[0].token, 'fcm_device_token_abc123456');
    assert.equal(sentMessages[0].android.priority, 'high');
    assert.equal(
      sentMessages[0].android.notification.channelId,
      'tameni_urgent_escalation_channel'
    );
    assert.ok(
      deliveries.some(
        (d) =>
          d.channel === 'firebase_fcm' &&
          d.maskedRecipient === 'fcm_***123456' &&
          d.status === 'dispatched'
      )
    );
  });

  it('serves root health, protects /api/v1/cron/watchdog with CRON_SECRET, and works via Vercel api/index.js handler', async () => {
    const prevCronSecret = process.env.CRON_SECRET;

    try {
      // 1. Root health endpoint
      const rootRes = await request(app).get('/');
      assert.equal(rootRes.status, 200);
      assert.equal(rootRes.body.status, 'ok');
      assert.equal(rootRes.body.health, '/api/v1/health');

      // 2. Unconfigured CRON_SECRET -> 503
      delete process.env.CRON_SECRET;
      const unconfiguredRes = await request(app).get('/api/v1/cron/watchdog');
      assert.equal(unconfiguredRes.status, 503);
      assert.equal(unconfiguredRes.body.error, 'CRON_SECRET_NOT_CONFIGURED');

      // 3. Configured CRON_SECRET -> 401 when missing/invalid, 200 when authorized
      process.env.CRON_SECRET = 'super-secret-cron-token';

      const missingSecretRes = await request(app).get('/api/v1/cron/watchdog');
      assert.equal(missingSecretRes.status, 401);
      assert.equal(missingSecretRes.body.error, 'UNAUTHORIZED_CRON');

      const wrongSecretRes = await request(app)
        .post('/api/v1/cron/watchdog')
        .set('Authorization', 'Bearer wrong-token');
      assert.equal(wrongSecretRes.status, 401);

      const bearerRes = await request(app)
        .get('/api/v1/cron/watchdog')
        .set('Authorization', 'Bearer super-secret-cron-token');
      assert.equal(bearerRes.status, 200);
      assert.equal(bearerRes.body.status, 'ok');
      assert.equal(typeof bearerRes.body.escalatedCount, 'number');
      assert.ok(Array.isArray(bearerRes.body.escalatedCycles));

      const headerRes = await request(app)
        .post('/api/v1/cron/watchdog')
        .set('x-cron-secret', 'super-secret-cron-token');
      assert.equal(headerRes.status, 200);
      assert.equal(headerRes.body.status, 'ok');

      // 4. Direct Vercel Express preset & serverless entrypoints execution
      for (const entryPath of ['../src/app', '../src/server', '../api/index']) {
        const entryHandler = require(entryPath);
        const entryRootRes = await request(entryHandler).get('/');
        assert.equal(entryRootRes.status, 200);
        assert.equal(entryRootRes.body.status, 'ok');
        assert.equal(entryRootRes.body.health, '/api/v1/health');

        const entryHealthRes = await request(entryHandler).get('/api/v1/health');
        assert.equal(entryHealthRes.status, 200);
        assert.equal(entryHealthRes.body.status, 'ok');
        assert.equal(entryHealthRes.body.service, 'tameni-backend');
      }
    } finally {
      if (prevCronSecret === undefined) {
        delete process.env.CRON_SECRET;
      } else {
        process.env.CRON_SECRET = prevCronSecret;
      }
    }
  });

  it('serves /api/v1/ping, /api/v1/app-info, and RBAC-guarded caregiver biometric lock sync', async () => {
    const prevMaint = process.env.MAINTENANCE_MODE;
    const prevMsg = process.env.MAINTENANCE_MESSAGE;
    const prevMinVer = process.env.MIN_SUPPORTED_VERSION;

    try {
      // 1. Ping returns accurate UTC timestamp
      const pingRes = await request(app).get('/api/v1/ping');
      assert.equal(pingRes.status, 200);
      assert.equal(pingRes.body.status, 'ok');
      assert.equal(typeof pingRes.body.epochMs, 'number');
      assert.ok(!Number.isNaN(Date.parse(pingRes.body.serverTimeUtc)));

      // 2. App-info reflects maintenance & version settings
      process.env.MAINTENANCE_MODE = 'true';
      process.env.MAINTENANCE_MESSAGE = 'صيانة دورية قصيرة';
      process.env.MIN_SUPPORTED_VERSION = '2.0.0';

      const infoRes = await request(app).get('/api/v1/app-info');
      assert.equal(infoRes.status, 200);
      assert.equal(infoRes.body.maintenanceMode, true);
      assert.equal(infoRes.body.maintenanceMessage, 'صيانة دورية قصيرة');
      assert.equal(infoRes.body.minSupportedVersion, '2.0.0');

      // 3. Biometric lock sync requires verified caregiver (RBAC) + logs audit
      const regRes = await request(app)
        .post('/api/v1/auth/elder/register')
        .send({ deviceName: 'هاتف الوالد' });
      const { elderId, token: elderToken } = regRes.body;

      const otpRes = await request(app)
        .post('/api/v1/pairing/tokens')
        .set('Authorization', `Bearer ${elderToken}`);
      const pairRes = await request(app).post('/api/v1/pairing/verify').send({
        elderId,
        otpCode: otpRes.body.otpCode,
        caregiverName: 'عمر',
      });
      const caregiverToken = pairRes.body.token;

      const forbiddenBio = await request(app)
        .put(`/api/v1/elders/${elderId}/security/biometric`)
        .set('Authorization', `Bearer ${elderToken}`)
        .send({ enabled: true });
      assert.equal(forbiddenBio.status, 403);

      const invalidBio = await request(app)
        .put(`/api/v1/elders/${elderId}/security/biometric`)
        .set('Authorization', `Bearer ${caregiverToken}`)
        .send({ enabled: 'yes' });
      assert.equal(invalidBio.status, 400);

      const bioRes = await request(app)
        .put(`/api/v1/elders/${elderId}/security/biometric`)
        .set('Authorization', `Bearer ${caregiverToken}`)
        .send({ enabled: true });
      assert.equal(bioRes.status, 200);
      assert.equal(bioRes.body.biometricLockEnabled, true);

      const dashRes = await request(app)
        .get(`/api/v1/elders/${elderId}/dashboard`)
        .set('Authorization', `Bearer ${caregiverToken}`);
      assert.equal(dashRes.status, 200);
      assert.equal(dashRes.body.biometricLockEnabled, true);

      const auditRes = await request(app)
        .get(`/api/v1/elders/${elderId}/audit-logs`)
        .set('Authorization', `Bearer ${caregiverToken}`);
      assert.ok(
        auditRes.body.logs.some((l) => l.action === 'BIOMETRIC_LOCK_UPDATED')
      );
    } finally {
      if (prevMaint === undefined) delete process.env.MAINTENANCE_MODE;
      else process.env.MAINTENANCE_MODE = prevMaint;
      if (prevMsg === undefined) delete process.env.MAINTENANCE_MESSAGE;
      else process.env.MAINTENANCE_MESSAGE = prevMsg;
      if (prevMinVer === undefined) delete process.env.MIN_SUPPORTED_VERSION;
      else process.env.MIN_SUPPORTED_VERSION = prevMinVer;
    }
  });
});
