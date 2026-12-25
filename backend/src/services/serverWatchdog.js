const { getEnv } = require('../config/env');
const CaregiverAlert = require('../models/CaregiverAlert');
const CheckInCycle = require('../models/CheckInCycle');
const Elder = require('../models/Elder');
const SecurityAuditLog = require('../models/SecurityAuditLog');
const {
  dispatchEmergencyToContacts,
  dispatchStage2PersonalMessages,
} = require('./emergencyDispatcher');

function formatCycleId(localDate, hour, minute) {
  const y = localDate.getUTCFullYear();
  const m = String(localDate.getUTCMonth() + 1).padStart(2, '0');
  const d = String(localDate.getUTCDate()).padStart(2, '0');
  const hh = String(hour).padStart(2, '0');
  const mm = String(minute).padStart(2, '0');
  return `cycle-${y}-${m}-${d}-${hh}${mm}`;
}

/**
 * Evaluates all enabled elder schedules and escalates missed check-ins
 * automatically even if the elder device lost power or connectivity.
 */
async function runWatchdogSweep({
  now = new Date(),
  fetchImpl = globalThis.fetch,
} = {}) {
  const env = getEnv();
  const elders = await Elder.find({ 'schedule.isEnabled': true });
  const escalatedCycles = [];

  for (const elder of elders) {
    const schedule = elder.schedule || {};
    const offsetMinutes = Number.isFinite(schedule.timezoneOffsetMinutes)
      ? schedule.timezoneOffsetMinutes
      : 120;
    const slots =
      Array.isArray(schedule.slots) && schedule.slots.length > 0
        ? schedule.slots
        : [{ hour: schedule.hour ?? 9, minute: schedule.minute ?? 0 }];

    const escalationMinutes =
      (schedule.stage1Minutes ?? 30) +
      (schedule.stage2Minutes ?? 15) +
      (schedule.stage3Minutes ?? 15) +
      env.watchdogGraceMinutes;

    const elderLocalNowMs = now.getTime() + offsetMinutes * 60_000;
    const elderLocalToday = new Date(elderLocalNowMs);

    for (const dayDelta of [0, -1]) {
      const localDay = new Date(
        Date.UTC(
          elderLocalToday.getUTCFullYear(),
          elderLocalToday.getUTCMonth(),
          elderLocalToday.getUTCDate() + dayDelta
        )
      );

      for (const slot of slots) {
        const scheduledLocalMs = Date.UTC(
          localDay.getUTCFullYear(),
          localDay.getUTCMonth(),
          localDay.getUTCDate(),
          slot.hour,
          slot.minute
        );
        const scheduledUtc = new Date(
          scheduledLocalMs - offsetMinutes * 60_000
        );
        const deadlineMs =
          scheduledUtc.getTime() + escalationMinutes * 60_000;
        const overdueMs = now.getTime() - deadlineMs;

        if (overdueMs < 0 || overdueMs > 12 * 3600_000) {
          continue;
        }

        const cycleId = formatCycleId(localDay, slot.hour, slot.minute);
        const existingCycle = await CheckInCycle.findOne({
          elderId: elder.elderId,
          cycleId,
        });

        if (
          existingCycle &&
          (existingCycle.currentStage === 'ACKNOWLEDGED' ||
            existingCycle.currentStage === 'ESCALATED_EMERGENCY')
        ) {
          continue;
        }

        const fromStage = existingCycle ? existingCycle.currentStage : 'IDLE';
        await CheckInCycle.findOneAndUpdate(
          { elderId: elder.elderId, cycleId },
          {
            $set: {
              elderId: elder.elderId,
              cycleId,
              currentStage: 'ESCALATED_EMERGENCY',
              scheduledAt: scheduledUtc,
              stageEnteredAt: now,
              nextEscalationAt: null,
              escalatedAt: now,
            },
            $push: {
              history: {
                fromStage,
                toStage: 'ESCALATED_EMERGENCY',
                timestamp: now,
                reason: 'server_watchdog_missed_checkin',
              },
            },
          },
          { upsert: true, new: true }
        );

        const canAlert =
          !elder.lastEmergencyAlertAt ||
          now.getTime() - elder.lastEmergencyAlertAt.getTime() >=
            env.emergencyAlertCooldownMs;

        if (canAlert) {
          elder.lastEmergencyAlertAt = now;
          await elder.save();

          const deliveries = await dispatchEmergencyToContacts({
            elder,
            cycleId,
            reason: 'server_watchdog_missed_checkin',
            fetchImpl,
          });

          await CaregiverAlert.create({
            elderId: elder.elderId,
            cycleId,
            type: 'ESCALATED_EMERGENCY',
            message: `Watchdog escalated missed check-in (${cycleId}).`,
            deliveries,
            createdAt: now,
          });

          await SecurityAuditLog.create({
            elderId: elder.elderId,
            action: 'WATCHDOG_ESCALATION_TRIGGERED',
            actorId: 'server_watchdog',
            actorRole: 'system',
            summary: `Missed check-in cycle ${cycleId} auto-escalated.`,
            timestamp: now,
          });
        }

        escalatedCycles.push({ elderId: elder.elderId, cycleId });
      }
    }
  }

  const stage2DispatchedCycles = [];
  const pendingStage2Cycles = await CheckInCycle.find({
    currentStage: 'ESCALATED_EMERGENCY',
    stage2DispatchedAt: null,
    escalatedAt: { $ne: null },
  });

  for (const cycle of pendingStage2Cycles) {
    const elder = await Elder.findOne({ elderId: cycle.elderId }).lean();
    if (!elder) continue;
    const stage2DelayMinutes = elder.schedule?.stage2AfterMinutes ?? 2880;
    const elapsedMs = now.getTime() - new Date(cycle.escalatedAt).getTime();
    if (elapsedMs < stage2DelayMinutes * 60_000) {
      continue;
    }

    cycle.stage2DispatchedAt = now;
    await cycle.save();

    const deliveries = await dispatchStage2PersonalMessages({
      elder,
      cycleId: cycle.cycleId,
      fetchImpl,
    });

    if (deliveries.length > 0) {
      await CaregiverAlert.create({
        elderId: elder.elderId,
        cycleId: cycle.cycleId,
        type: 'ESCALATED_EMERGENCY',
        message: `Stage-2 personal messages dispatched (${cycle.cycleId}).`,
        deliveries,
        createdAt: now,
      });
    }
    stage2DispatchedCycles.push({
      elderId: elder.elderId,
      cycleId: cycle.cycleId,
    });
  }

  return { escalatedCycles, stage2DispatchedCycles };
}

function startWatchdogLoop(intervalMs = 60_000) {
  const timer = setInterval(() => {
    runWatchdogSweep().catch((err) => {
      console.error('Server watchdog sweep error:', err);
    });
  }, intervalMs);
  if (typeof timer.unref === 'function') {
    timer.unref();
  }
  return timer;
}

module.exports = {
  runWatchdogSweep,
  startWatchdogLoop,
};
