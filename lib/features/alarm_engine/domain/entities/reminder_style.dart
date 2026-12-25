/// Reminder presentation mode when a scheduled daily check-in fires.
enum ReminderStyle {
  fullScreenCall('full_screen_call'),
  notification('notification');

  const ReminderStyle(this.wireValue);

  final String wireValue;

  static ReminderStyle fromWireValue(String? raw) {
    if (raw == ReminderStyle.notification.wireValue) {
      return ReminderStyle.notification;
    }
    return ReminderStyle.fullScreenCall;
  }
}
