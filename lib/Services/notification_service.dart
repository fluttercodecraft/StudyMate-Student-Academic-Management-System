import 'package:study_mate/data/dummy_data.dart';

/// Frontend notification service delegating to local [AppDataStore].
class NotificationService {
  NotificationService._();

  static void sendNotification({
    required String userId,
    required String title,
    required String message,
    required String type,
    String? relatedId,
  }) {
    AppDataStore.instance.sendNotification(
      userId: userId,
      title: title,
      message: message,
      type: type,
      relatedId: relatedId,
    );
  }

  static int broadcastToAudience({
    required String department,
    required String semester,
    String? section,
    required String title,
    required String message,
    required String type,
    String? relatedId,
  }) {
    return AppDataStore.instance.broadcastToAudience(
      department: department,
      semester: semester,
      section: section,
      title: title,
      message: message,
      type: type,
      relatedId: relatedId,
    );
  }

  static void markAllAsRead(String uid) {
    AppDataStore.instance.markAllNotificationsRead(uid);
  }
}
