import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:study_mate/core/services/supabase_service.dart';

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
              final targetUser = row['userId'] ?? row['user_id'];
              final isRead = row['isRead'] ?? row['is_read'] ?? false;
              if (targetUser == uid && !isRead) {
                _showNotification(
                  id: row['id'].hashCode,
                  title: row['title'] ?? 'StudyMate Update',
                  body: row['message'] ?? 'You have a new academic update.',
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
      id,
      title,
      body,
      NotificationDetails(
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
}
