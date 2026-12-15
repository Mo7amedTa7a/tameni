/**
 * Validates and sorts daily alarm time slots to prevent overlapping escalation chains.
 */
function normalizeAndValidateSlots({
  slots,
  fallbackHour = 9,
  fallbackMinute = 0,
  stage1Minutes = 30,
  stage2Minutes = 15,
  stage3Minutes = 15,
  minBufferMinutes = 15,
}) {
  const rawList =
    Array.isArray(slots) && slots.length > 0
      ? slots
      : [{ hour: fallbackHour, minute: fallbackMinute }];

  if (rawList.length > 12) {
    return {
      valid: false,
      error: 'TOO_MANY_SLOTS',
      message: 'Maximum of 12 daily check-in slots allowed.',
      minGapMinutes:
        stage1Minutes + stage2Minutes + stage3Minutes + minBufferMinutes,
    };
  }

  const uniqueMap = new Map();
  for (const item of rawList) {
    const hour = Number(item?.hour);
    const minute = Number(item?.minute);
    if (
      !Number.isInteger(hour) ||
      hour < 0 ||
      hour > 23 ||
      !Number.isInteger(minute) ||
      minute < 0 ||
      minute > 59
    ) {
      return {
        valid: false,
        error: 'INVALID_SLOT_TIME',
        message: 'Each slot requires valid integer hour (0-23) and minute (0-59).',
        minGapMinutes:
          stage1Minutes + stage2Minutes + stage3Minutes + minBufferMinutes,
      };
    }
    const key = hour * 60 + minute;
    uniqueMap.set(key, { hour, minute });
  }

  const sortedEntries = Array.from(uniqueMap.entries()).sort((a, b) => a[0] - b[0]);
  const minGapMinutes =
    stage1Minutes + stage2Minutes + stage3Minutes + minBufferMinutes;

  for (let i = 0; i < sortedEntries.length; i++) {
    for (let j = i + 1; j < sortedEntries.length; j++) {
      const diff = Math.abs(sortedEntries[j][0] - sortedEntries[i][0]);
      const circularDiff = Math.min(diff, 1440 - diff);
      if (circularDiff < minGapMinutes) {
        return {
          valid: false,
          error: 'SCHEDULE_SLOTS_OVERLAP',
          message: `Slots must be separated by at least ${minGapMinutes} minutes to avoid escalation overlap.`,
          minGapMinutes,
        };
      }
    }
  }

  return {
    valid: true,
    minGapMinutes,
    slots: sortedEntries.map(([, value]) => value),
  };
}

module.exports = { normalizeAndValidateSlots };
