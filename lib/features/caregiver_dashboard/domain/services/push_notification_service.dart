/// Abstraction for Firebase Cloud Messaging push notifications on caregiver devices.
abstract interface class PushNotificationService {
  bool get isInitialized;
  Future<bool> initialize();
  Future<String?> getDeviceToken();
}
