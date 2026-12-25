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

  it('creates high-entropy /status/:token links, revokes on ACKNOWLEDGED, and dispatches Stage-2 personal messages', async () => {
    const regRes = await request(app)
      .post('/api/v1/auth/elder/register')
      .send({ deviceName: 'هاتف الوالدة' });
    const { elderId, token: elderToken } = regRes.body;

    const otpRes = await request(app)
      .post('/api/v1/pairing/tokens')
      .set('Authorization', `Bearer ${elderToken}`);
    const pairRes = await request(app).post('/api/v1/pairing/verify').send({
      elderId,
      otpCode: otpRes.body.otpCode,
      caregiverName: 'طارق',
    });
    const caregiverToken = pairRes.body.token;

    // Configure reminderStyle + stage2AfterMinutes=60
    const schedRes = await request(app)
      .put(`/api/v1/elders/${elderId}/schedule`)
      .set('Authorization', `Bearer ${caregiverToken}`)
      .send({
        hour: 9,
        minute: 0,
        reminderStyle: 'notification',
        stage2AfterMinutes: 60,
      });
    assert.equal(schedRes.status, 200);
    assert.equal(schedRes.body.schedule.reminderStyle, 'notification');
    assert.equal(schedRes.body.schedule.stage2AfterMinutes, 60);

    // Add emergency contact with encrypted/private personalMessage
    const contactRes = await request(app)
      .post(`/api/v1/elders/${elderId}/emergency-contacts`)
      .set('Authorization', `Bearer ${caregiverToken}`)
      .send({
        name: 'طارق',
        relationship: 'الابن',
        phone: '+201099887766',
        personalMessage: 'المفتاح الاحتياطي عند الجار في الشقة المقابلة',
      });
    assert.equal(contactRes.status, 201);
    assert.equal(contactRes.body.hasPersonalMessage, true);

    // Audit log must NEVER leak personalMessage content
    const auditRes = await request(app)
      .get(`/api/v1/elders/${elderId}/audit-logs`)
      .set('Authorization', `Bearer ${caregiverToken}`);
    assert.ok(
      !JSON.stringify(auditRes.body.logs).includes('المفتاح الاحتياطي')
    );

    // Create status link directly and verify privacy headers + active JSON/HTML
    const { createStatusLink } = require('../src/services/statusLinkService');
    const createdLink = await createStatusLink({
      elderId,
      cycleId: 'cycle-status-1',
      kind: 'check_in_escalation',
    });
    const statusJson = await request(app)
      .get(`/status/${createdLink.rawToken}?format=json`);
    assert.equal(statusJson.status, 200);
    assert.equal(statusJson.body.status, 'active');
    assert.match(statusJson.headers['x-robots-tag'], /noindex/i);
    assert.equal(statusJson.headers['referrer-policy'], 'no-referrer');

    // Syncing ACKNOWLEDGED revokes the temporary status link immediately
    const ackRes = await request(app)
      .post(`/api/v1/elders/${elderId}/check-ins/sync`)
      .set('Authorization', `Bearer ${elderToken}`)
      .send({
        cycles: [
          {
            cycleId: 'cycle-status-1',
            currentStage: 'ACKNOWLEDGED',
            scheduledAt: '2026-12-25T07:00:00.000Z',
            stageEnteredAt: '2026-12-25T07:05:00.000Z',
            acknowledgedAt: '2026-12-25T07:05:00.000Z',
          },
        ],
      });
    assert.equal(ackRes.status, 200);

    const revokedJson = await request(app)
      .get(`/status/${createdLink.rawToken}?format=json`);
    assert.equal(revokedJson.status, 200);
    assert.equal(revokedJson.body.status, 'revoked');
    assert.equal(revokedJson.body.mapsUrl, undefined);

    // Watchdog Stage-2 personal message dispatch after stage2AfterMinutes elapses
    const CheckInCycle = require('../src/models/CheckInCycle');
    const escalatedAt = new Date('2026-12-20T08:00:00.000Z');
    await CheckInCycle.create({
      elderId,
      cycleId: 'cycle-stage2-test',
      currentStage: 'ESCALATED_EMERGENCY',
      scheduledAt: new Date('2026-12-20T07:00:00.000Z'),
      stageEnteredAt: escalatedAt,
      escalatedAt,
    });

    const sweep = await runWatchdogSweep({
      now: new Date('2026-12-20T09:05:00.000Z'),
    });
    assert.ok(
      sweep.stage2DispatchedCycles.some(
        (c) => c.elderId === elderId && c.cycleId === 'cycle-stage2-test'
      )
    );
  });

  it('enforces Instant SOS (idempotency, 2/day quota, resolve revokes link) and Nearby SOS geo-query + abuse report', async () => {
    const reg1 = await request(app)
      .post('/api/v1/auth/elder/register')
      .send({ deviceName: 'المستغيث 1' });
    const { elderId: elder1, token: token1 } = reg1.body;

    const reg2 = await request(app)
      .post('/api/v1/auth/elder/register')
      .send({ deviceName: 'مستخدم قريب 2' });
    const { token: token2 } = reg2.body;

    // Enable nearby SOS broadcast without sharing phone
    const bcRes = await request(app)
      .put(`/api/v1/elders/${elder1}/sos/broadcast`)
      .set('Authorization', `Bearer ${token1}`)
      .send({ broadcastToNearby: true, sharePhoneWithNearby: false });
    assert.equal(bcRes.status, 200);
    assert.equal(bcRes.body.sosSettings.broadcastToNearby, true);

    // 1. Trigger SOS #1 with Idempotency-Key
    const sos1 = await request(app)
      .post(`/api/v1/elders/${elder1}/sos`)
      .set('Authorization', `Bearer ${token1}`)
      .set('Idempotency-Key', 'idem-sos-001')
      .send({
        source: 'app',
        location: { latitude: 30.0444, longitude: 31.2357 },
      });
    assert.equal(sos1.status, 201);
    assert.equal(sos1.body.remainingDailyQuota, 1);
    const sosId1 = sos1.body.sos.sosId;

    // Replay with same Idempotency-Key returns 200 idempotently without consuming quota
    const sos1Replay = await request(app)
      .post(`/api/v1/elders/${elder1}/sos`)
      .set('Authorization', `Bearer ${token1}`)
      .set('Idempotency-Key', 'idem-sos-001')
      .send({ source: 'app' });
    assert.equal(sos1Replay.status, 200);
    assert.equal(sos1Replay.body.idempotentReplay, true);

    // 2. Nearby user queries within 5km and sees SOS #1 (without phone because sharePhone=false)
    const nearbyRes = await request(app)
      .get('/api/v1/sos/nearby?lat=30.0450&lng=31.2360&radiusKm=5')
      .set('Authorization', `Bearer ${token2}`);
    assert.equal(nearbyRes.status, 200);
    const found = nearbyRes.body.alerts.find((a) => a.sosId === sosId1);
    assert.ok(found);
    assert.equal(found.contactPhone, null);
    assert.ok(found.distanceMeters < 500);

    // 3. Report abuse on SOS #1
    const reportRes = await request(app)
      .post(`/api/v1/sos/alerts/${sosId1}/report`)
      .set('Authorization', `Bearer ${token2}`)
      .send({ reason: 'false_alarm_test' });
    assert.equal(reportRes.status, 200);
    assert.equal(reportRes.body.reported, true);

    // 4. Resolve SOS #1 -> status link revoked
    const resolveRes = await request(app)
      .post(`/api/v1/elders/${elder1}/sos/${sosId1}/resolve`)
      .set('Authorization', `Bearer ${token1}`);
    assert.equal(resolveRes.status, 200);
    assert.equal(resolveRes.body.statusLinkRevoked, true);

    // 5. Trigger SOS #2 -> succeeds (remaining 0), SOS #3 -> 429 daily quota exceeded
    const sos2 = await request(app)
      .post(`/api/v1/elders/${elder1}/sos`)
      .set('Authorization', `Bearer ${token1}`)
      .send({ source: 'widget' });
    assert.equal(sos2.status, 201);
    assert.equal(sos2.body.remainingDailyQuota, 0);

    const sos3 = await request(app)
      .post(`/api/v1/elders/${elder1}/sos`)
      .set('Authorization', `Bearer ${token1}`)
      .send({ source: 'app' });
    assert.equal(sos3.status, 429);
    assert.equal(sos3.body.error, 'SOS_DAILY_QUOTA_EXCEEDED');
  });

  it('supports Daily Deeds, Notifications, Support Tickets, Donations, Profile, Logout revocation, and Hard Account Deletion', async () => {
    const reg = await request(app)
      .post('/api/v1/auth/elder/register')
      .send({ deviceName: 'جهاز الاختبار الشامل' });
    const { elderId, token } = reg.body;

    // 1. Daily deed
    const deedRes = await request(app).get('/api/v1/daily-deeds/random');
    assert.equal(deedRes.status, 200);
    assert.ok(deedRes.body.deed.titleAr);

    // 2. Profile update & realtime-status
    const profRes = await request(app)
      .put(`/api/v1/elders/${elderId}/profile`)
      .set('Authorization', `Bearer ${token}`)
      .send({ fullName: 'الحاج محمود', age: 72, gender: 'male', phone: '+201011223344' });
    assert.equal(profRes.status, 200);
    assert.equal(profRes.body.profile.fullName, 'الحاج محمود');

    const rtRes = await request(app)
      .get(`/api/v1/elders/${elderId}/realtime-status`)
      .set('Authorization', `Bearer ${token}`);
    assert.equal(rtRes.status, 200);
    assert.equal(rtRes.body.elderId, elderId);

    // 3. Support tickets (open -> duplicate blocked 409 -> add reply -> unread)
    const typesRes = await request(app).get('/api/v1/support/types');
    assert.equal(typesRes.status, 200);
    assert.ok(typesRes.body.types.length >= 4);

    const tkt1 = await request(app)
      .post(`/api/v1/elders/${elderId}/support/tickets`)
      .set('Authorization', `Bearer ${token}`)
      .send({
        typeCode: 'alarm_issue',
        subject: 'استفسار عن صوت المنبه',
        message: 'كيف أرفع صوت المنبه لأعلى مستوى؟',
      });
    assert.equal(tkt1.status, 201);
    const ticketId = tkt1.body.ticket.ticketId;

    const dupTkt = await request(app)
      .post(`/api/v1/elders/${elderId}/support/tickets`)
      .set('Authorization', `Bearer ${token}`)
      .send({
        typeCode: 'suggestion',
        subject: 'تذكرة مكررة',
        message: 'اختبار المنع',
      });
    assert.equal(dupTkt.status, 409);

    const msgRes = await request(app)
      .post(`/api/v1/elders/${elderId}/support/tickets/${ticketId}/messages`)
      .set('Authorization', `Bearer ${token}`)
      .send({ message: 'شكراً لكم' });
    assert.equal(msgRes.status, 200);
    assert.equal(msgRes.body.ticket.messages.length, 2);

    // 4. Donations catalog + manual receipt with idempotency
    const pkgRes = await request(app).get('/api/v1/packages/donations');
    assert.equal(pkgRes.status, 200);
    assert.ok(pkgRes.body.packages.length >= 3);

    const donRes = await request(app)
      .post(`/api/v1/elders/${elderId}/donations/manual`)
      .set('Authorization', `Bearer ${token}`)
      .set('Idempotency-Key', 'don-idem-1')
      .send({
        packageId: 'support_alerts_50',
        paymentMethod: 'instapay',
        referenceCode: 'IP-987654',
      });
    assert.equal(donRes.status, 201);
    assert.equal(donRes.body.receipt.status, 'pending_review');

    // 5. Notifications list & mark-read
    const notifRes = await request(app)
      .get(`/api/v1/elders/${elderId}/notifications`)
      .set('Authorization', `Bearer ${token}`);
    assert.equal(notifRes.status, 200);
    const markRes = await request(app)
      .post(`/api/v1/elders/${elderId}/notifications/mark-read`)
      .set('Authorization', `Bearer ${token}`);
    assert.equal(markRes.status, 200);

    // 6. Logout revokes JWT immediately (subsequent request -> 401)
    const logoutRes = await request(app)
      .post('/api/v1/auth/logout')
      .set('Authorization', `Bearer ${token}`);
    assert.equal(logoutRes.status, 200);

    const revokedAttempt = await request(app)
      .get(`/api/v1/elders/${elderId}/profile`)
      .set('Authorization', `Bearer ${token}`);
    assert.equal(revokedAttempt.status, 401);
    assert.equal(revokedAttempt.body.error, 'TOKEN_REVOKED');

    // 7. Re-register same elderId to get fresh token, then Hard-Delete Account -> purges all data
    const reReg = await request(app)
      .post('/api/v1/auth/elder/register')
      .send({ elderId, deviceName: 'جهاز الاختبار الشامل' });
    const freshToken = reReg.body.token;

    const delRes = await request(app)
      .delete('/api/v1/auth/account')
      .set('Authorization', `Bearer ${freshToken}`);
    assert.equal(delRes.status, 200);
    assert.equal(delRes.body.deleted, true);

    const afterDelete = await request(app)
      .get(`/api/v1/elders/${elderId}/profile`)
      .set('Authorization', `Bearer ${freshToken}`);
    assert.equal(afterDelete.status, 401);
  });

  it('registers & logs in via Egyptian 14-digit National ID (hashed, masked, blocked check) and pairs across two separate phones using OTP-only or National ID', async () => {
    // 1. Invalid National ID (bad governorate 99) -> 400
    const badNid = await request(app)
      .post('/api/v1/auth/register-national-id')
      .send({
        fullName: 'الحاج حسن',
        nationalId: '26505159901234',
        pin: '123456',
      });
    assert.equal(badNid.status, 400);

    // 2. Valid Egyptian National ID (1965-05-15, Cairo 01, odd 13th digit = male) with Arabic digits
    const regNid = await request(app)
      .post('/api/v1/auth/register-national-id')
      .send({
        fullName: 'الحاج حسن علي',
        nationalId: '٢٦٥٠٥١٥٠١٠١٢٣٤',
        pin: '٢٤٦٨١٠',
        phone: '+201055443322',
      });
    assert.equal(regNid.status, 201);
    assert.equal(regNid.body.nationalIdMasked, '**********1234');
    assert.equal(regNid.body.profile.gender, 'male');
    assert.ok(regNid.body.profile.age >= 60);
    const { elderId, token: elderToken } = regNid.body;

    // Duplicate National ID rejected -> 409
    const dupNid = await request(app)
      .post('/api/v1/auth/register-national-id')
      .send({
        fullName: 'شخص آخر',
        nationalId: '26505150101234',
        pin: '999999',
      });
    assert.equal(dupNid.status, 409);

    // Stored DB document has SHA-256 hash, NEVER plaintext 14-digit National ID
    const Elder = require('../src/models/Elder');
    const elderDoc = await Elder.findOne({ elderId }).lean();
    assert.ok(elderDoc.nationalIdHash && elderDoc.nationalIdHash.length === 64);
    assert.ok(!JSON.stringify(elderDoc).includes('26505150101234'));

    // Login with National ID + wrong PIN -> 401; correct PIN -> 200
    const badLogin = await request(app)
      .post('/api/v1/auth/login-national-id')
      .send({ nationalId: '26505150101234', pin: '000000' });
    assert.equal(badLogin.status, 401);

    const goodLogin = await request(app)
      .post('/api/v1/auth/login-national-id')
      .send({ nationalId: '26505150101234', pin: '246810' });
    assert.equal(goodLogin.status, 200);
    assert.equal(goodLogin.body.elderId, elderId);

    // 3. TRUE TWO-PHONE PAIRING: Elder (Phone A) generates OTP, Caregiver (Phone B) pairs with ONLY otpCode + caregiverName (NO elderId!)
    const otp1Res = await request(app)
      .post('/api/v1/pairing/tokens')
      .set('Authorization', `Bearer ${elderToken}`);
    assert.equal(otp1Res.status, 201);

    const pairOtpOnly = await request(app).post('/api/v1/pairing/verify').send({
      otpCode: otp1Res.body.otpCode,
      caregiverName: 'الابن محمد',
    });
    assert.equal(pairOtpOnly.status, 200);
    assert.equal(pairOtpOnly.body.elderId, elderId);
    assert.equal(pairOtpOnly.body.elderNationalIdMasked, '**********1234');
    const caregiverToken = pairOtpOnly.body.token;

    // 4. Pair second family member using Elder's National ID + OTP
    const otp2Res = await request(app)
      .post('/api/v1/pairing/tokens')
      .set('Authorization', `Bearer ${elderToken}`);
    const pairByNid = await request(app).post('/api/v1/pairing/verify').send({
      elderNationalId: '26505150101234',
      otpCode: otp2Res.body.otpCode,
      caregiverName: 'الابنة منى',
    });
    assert.equal(pairByNid.status, 200);
    assert.equal(pairByNid.body.elderId, elderId);

    // 5. Bidirectional sync: Caregiver updates schedule on Phone B -> Elder pulls it on Phone A!
    const schedUpdate = await request(app)
      .put(`/api/v1/elders/${elderId}/schedule`)
      .set('Authorization', `Bearer ${caregiverToken}`)
      .send({
        slots: [
          { hour: 8, minute: 30 },
          { hour: 20, minute: 30 },
        ],
      });
    assert.equal(schedUpdate.status, 200);

    const elderPull = await request(app)
      .get(`/api/v1/elders/${elderId}/schedule`)
      .set('Authorization', `Bearer ${elderToken}`);
    assert.equal(elderPull.status, 200);
    assert.equal(elderPull.body.schedule.slots.length, 2);
    assert.equal(elderPull.body.pairedCaregivers.length, 2);

    // 6. Blocked account returns 403 ACCOUNT_BLOCKED on login
    await Elder.updateOne(
      { elderId },
      { $set: { isBlocked: true, blockedReason: 'مخالفة شروط الاستخدام' } }
    );
    const blockedLogin = await request(app)
      .post('/api/v1/auth/login-national-id')
      .send({ nationalId: '26505150101234', pin: '246810' });
    assert.equal(blockedLogin.status, 403);
    assert.equal(blockedLogin.body.error, 'ACCOUNT_BLOCKED');
  });
});
