/// Web stub for `android_alarm_manager_plus` (exact native wake alarms run on Android/iOS).
Future<void> initializeAndroidAlarmManager() async {}

Future<void> scheduleAndroidExactWakeAlarm({
  required DateTime whenLocal,
  required int alarmId,
}) async {}

Future<void> cancelAndroidExactWakeAlarm(int alarmId) async {}
