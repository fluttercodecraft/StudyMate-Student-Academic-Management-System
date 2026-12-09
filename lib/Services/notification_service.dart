import 'package:flutter/foundation.dart';
import 'package:study_mate/core/services/supabase_service.dart';

/// Supabase-backed notifications. RLS limits recipients to their own rows and
/// limits notification creation to authorized teacher/admin workflows.
class NotificationService {
  NotificationService._();

  static Future<List<Map<String, dynamic>>> getNotifications(
    String userId,
  ) async {
    final rows = await SupabaseService.client
        .from('notifications')
        .select()
        .or('userId.eq.$userId,user_id.eq.$userId')
        .order('created_at', ascending: false);
    return rows.map((row) => Map<String, dynamic>.from(row)).toList();
  }

  static Future<void> sendNotification({
    required String userId,
    required String title,
    required String message,
    required String type,
    String? relatedId,
  }) async {
    try {
      final senderId = SupabaseService.currentUserId;
      await SupabaseService.client.from('notifications').insert({
        'userId': userId,
        'user_id': userId,
        'title': title,
        'message': message,
        'type': type,
        'relatedId': relatedId,
        'related_id': relatedId,
        'senderId': senderId,
        'sender_id': senderId,
        'isRead': false,
        'is_read': false,
      });
    } catch (error) {
      debugPrint('StudyMate sendNotification failed: $error');
    }
  }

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
      var query = SupabaseService.client
          .from('profiles')
          .select('id')
          .eq('role', 'student')
          .eq('department', department)
          .eq('semester', semester);
      if (section != null && section.isNotEmpty) {
        query = query.eq('section', section);
      }
      final recipients = await query;
      if (recipients.isEmpty) return 0;

      final senderId = SupabaseService.currentUserId;
      final rows = recipients.map((row) {
        final userId = row['id'].toString();
        return {
          'userId': userId,
          'user_id': userId,
          'title': title,
          'message': message,
          'type': type,
          'relatedId': relatedId,
          'related_id': relatedId,
          'senderId': senderId,
          'sender_id': senderId,
          'isRead': false,
          'is_read': false,
        };
      }).toList();

      await SupabaseService.client.from('notifications').insert(rows);
      return rows.length;
    } catch (error) {
      debugPrint('StudyMate broadcastToAudience failed: $error');
      return 0;
    }
  }

  static Future<void> markNotificationRead(String notificationId) async {
    await SupabaseService.client
        .from('notifications')
        .update({'isRead': true, 'is_read': true})
        .eq('id', notificationId);
  }

  static Future<void> markAllAsRead(String userId) async {
    await SupabaseService.client
        .from('notifications')
        .update({'isRead': true, 'is_read': true})
        .or('userId.eq.$userId,user_id.eq.$userId');
  }
}
