import '../../entities/online/online_notification.dart';
import '../../entities/online/quota_status.dart';
import '../../entities/online/smart_notification_preferences.dart';

abstract interface class OnlineNotificationRepository {
  Future<List<OnlineNotification>> listNotifications({
    int offset = 0,
    int limit = 20,
  });

  Future<int> countUnread();
  Future<void> markAsRead(String notificationId);
  Future<void> markAllAsRead();
  Stream<OnlineNotification> watchIncomingNotifications();

  Future<void> registerDeviceToken(String fcmToken);
  Future<void> unregisterDeviceToken(String fcmToken);

  Future<OperatorHealth> getOperatorHealth();

  Future<SmartNotificationPreferences> getNotificationPreferences();
  Future<SmartNotificationPreferences> updateNotificationPreferences(
    SmartNotificationPreferences preferences,
  );
}
