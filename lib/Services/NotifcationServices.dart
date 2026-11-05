import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:study_mate/core/services/supabase_service.dart';
import 'package:study_mate/core/services/supabase_database.dart';

class NotificationService {
  NotificationService._();

  static final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  static const AndroidNotificationChannel _channel =
      AndroidNotificationChannel(
    'studymate_notifications',
    'StudyMate Notifications',
    description: 'Assignment and academic updates',
    importance: Importance.max,
  );

  static StreamSubscription? _realtimeSubscription;

  static Future<void> initialize() async {
    if (kIsWeb) return;

    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings();

    const settings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _localNotifications.initialize(settings: settings);

    final androidPlugin = _localNotifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    await androidPlugin?.createNotificationChannel(_channel);

    // Listen to Supabase auth state to listen to in-app real-time notifications
    SupabaseService.client.auth.onAuthStateChange.listen((event) {
      final user = event.session?.user;
      if (user != null) {
        _subscribeToUserNotifications(user.id);
      } else {
        _realtimeSubscription?.cancel();
      }
    });

    final currentUser = SupabaseService.client.auth.currentUser;
    if (currentUser != null) {
      _subscribeToUserNotifications(currentUser.id);
    }
  }

  /// Subscribes to real-time notification records inserted for this user
  static void _subscribeToUserNotifications(String uid) {
    _realtimeSubscription?.cancel();

    try {
      _realtimeSubscription = SupabaseService.client
          .from('notifications')
          .stream(primaryKey: ['id'])
          .listen((rows) {
            for (final row in rows) {
              final targetUser = (row['userId'] ?? row['user_id'])?.toString();
              final isRead = row['isRead'] ?? row['is_read'] ?? false;
              if (targetUser == uid && isRead != true) {
                _showNotification(
                  id: (row['id'] ?? '').hashCode,
                  title: (row['title'] ?? 'StudyMate Update').toString(),
                  body: (row['message'] ?? 'You have a new academic update.').toString(),
                );
              }
            }
          }, onError: (err) {
            debugPrint('Error listening to notifications: $err');
          });
    } catch (e) {
      debugPrint('Could not subscribe to notifications: $e');
    }
  }

  static Future<void> _showNotification({
    required int id,
    required String title,
    required String body,
  }) async {
    await _localNotifications.show(
      id: id,
      title: title,
      body: body,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          _channel.id,
          _channel.name,
          channelDescription: _channel.description,
          importance: Importance.max,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
        ),
        iOS: const DarwinNotificationDetails(),
      ),
    );
  }

  /// Send an in-app notification stored in Supabase
  static Future<bool> sendNotification({
    required String userId,
    required String title,
    required String message,
    required String type,
    String? relatedId,
  }) async {
    try {
      final notifId = SupabaseDatabase.instance
              .ref('notifications/$userId')
              .push()
              .key ??
          DateTime.now().millisecondsSinceEpoch.toString();

      await SupabaseDatabase.instance
          .ref('notifications/$userId/$notifId')
          .set({
        'id': notifId,
        'userId': userId,
        'user_id': userId,
        'title': title,
        'message': message,
        'type': type,
        'relatedId': relatedId,
        'related_id': relatedId,
        'isRead': false,
        'is_read': false,
        'createdAt': DateTime.now().toIso8601String(),
      });
      return true;
    } catch (e) {
      debugPrint('Error sending notification to $userId: $e');
      return false;
    }
  }

  /// Broadcast notification to students matching department, semester and optional section
  static Future<int> broadcastToAudience({
    required String department,
    required String semester,
    String? section,
    required String title,
    required String message,
    required String type,
    String? relatedId,
  }) async {
    try {
      final snap = await SupabaseDatabase.instance.ref('users').get();
      final usersMap = snap.value;
      if (usersMap is! Map) return 0;

      int sent = 0;
      for (final entry in usersMap.entries) {
        if (entry.value is! Map) continue;
        final student = Map<String, dynamic>.from(entry.value as Map);
        final uid = entry.key.toString();

        final role = (student['role'] ?? '').toString().trim().toLowerCase();
        if (role != 'student') continue;

        final dept = (student['department'] ?? '').toString().trim();
        final sem = (student['semester'] ?? '').toString().trim();
        final sec = (student['section'] ?? '').toString().trim().toUpperCase();

        if (department.trim().isNotEmpty && dept.isNotEmpty && dept != department.trim()) {
          continue;
        }
        if (semester.trim().isNotEmpty && sem.isNotEmpty && sem != semester.trim()) {
          continue;
        }
        if (section != null &&
            section.trim().isNotEmpty &&
            sec.isNotEmpty &&
            sec != section.trim().toUpperCase()) {
          continue;
        }

        final ok = await sendNotification(
          userId: uid,
          title: title,
          message: message,
          type: type,
          relatedId: relatedId,
        );
        if (ok) sent++;
      }
      return sent;
    } catch (e) {
      debugPrint('Error broadcasting notification: $e');
      return 0;
    }
  }

  /// Mark all notifications as read for a given user
  static Future<void> markAllAsRead(String uid) async {
    try {
      await SupabaseService.client
          .from('notifications')
          .update({'isRead': true, 'is_read': true})
          .or('user_id.eq.$uid,userId.eq.$uid');
    } catch (e) {
      debugPrint('Error marking all as read: $e');
    }
  }
}
