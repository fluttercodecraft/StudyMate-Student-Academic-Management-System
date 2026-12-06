import 'package:study_mate/core/services/supabase_database.dart';
import 'package:study_mate/core/services/supabase_auth_compat.dart';
import 'package:flutter/material.dart';
import 'package:study_mate/features/student/screens/assignments_screen.dart';
import 'package:study_mate/features/student/screens/attendance_screen.dart';
import 'package:study_mate/features/student/screens/notes_screen.dart';
import 'package:study_mate/features/student/screens/quizzes_screen.dart';
import 'package:study_mate/features/student/screens/timetable_screen.dart';
import 'package:study_mate/features/student/screens/marks_screen.dart';
import 'package:study_mate/services/notification_service.dart';
import 'package:study_mate/core/theme/app_colors.dart';

class NotificationsScreen extends StatelessWidget {
  final Map<String, dynamic> profile;
  const NotificationsScreen({super.key, this.profile = const {}});

  static const Color primary = AppColors.primary;
  static const Color primaryDark = AppColors.primaryDark;
  static const Color background = AppColors.background;
  static const Color textDark = AppColors.textPrimary;
  static const Color textGrey = AppColors.textSecondary;

  DateTime? _toDate(dynamic value) {
    if (value is int) {
      return DateTime.fromMillisecondsSinceEpoch(value);
    }
    if (value is String) {
      return DateTime.tryParse(value);
    }
    return null;
  }

  String _formatTime(BuildContext context, DateTime date) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];

    return '${date.day} ${months[date.month - 1]}, '
        '${TimeOfDay.fromDateTime(date).format(context)}';
  }

  IconData _getIcon(String? type) {
    switch (type?.toLowerCase()) {
      case 'assignment':
        return Icons.assignment_rounded;
      case 'quiz':
        return Icons.quiz_rounded;
      case 'note':
        return Icons.sticky_note_2_rounded;
      case 'attendance':
        return Icons.fact_check_rounded;
      case 'class':
        return Icons.calendar_month_rounded;
      case 'mark':
        return Icons.grade_rounded;
      default:
        return Icons.notifications_active_rounded;
    }
  }

  Color _getColor(String? type) {
    switch (type?.toLowerCase()) {
      case 'assignment':
        return AppColors.warning;
      case 'quiz':
        return AppColors.purple;
      case 'note':
        return AppColors.pink;
      case 'attendance':
        return AppColors.success;
      case 'class':
        return AppColors.sky;
      case 'mark':
        return AppColors.success;
      default:
        return primary;
    }
  }

  Future<void> _markAsRead(String uid, String notificationId) async {
    await SupabaseDatabase.instance
        .ref('notifications/$uid/$notificationId')
        .update({'isRead': true, 'is_read': true});
  }

  void _navigateToTarget(BuildContext context, String? type) {
    switch (type?.toLowerCase()) {
      case 'assignment':
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const AssignmentsScreen()),
        );
        break;

      case 'note':
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const NotesScreen()),
        );
        break;

      case 'quiz':
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const QuizzesScreen()),
        );
        break;

      case 'attendance':
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const AttendanceScreen()),
        );
        break;

      case 'class':
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => TimetableScreen(profile: profile)),
        );
        break;

      case 'mark':
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const MarksScreen()),
        );
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final uid = SupabaseAuthCompat.instance.currentUser?.uid;

    if (uid == null) {
      return const Scaffold(
        backgroundColor: background,
        body: Center(child: Text('Please log in to view notifications.')),
      );
    }

    return Scaffold(
      backgroundColor: background,
      body: Column(
        children: [
          _header(context, uid),
          Expanded(
            child: StreamBuilder<DatabaseEvent>(
              stream: SupabaseDatabase.instance
                  .ref('notifications/$uid')
                  .onValue,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: Text(
                      'Unable to load notifications: ${snapshot.error}',
                      textAlign: TextAlign.center,
                    ),
                  );
                }

                if (snapshot.connectionState == ConnectionState.waiting &&
                    !snapshot.hasData) {
                  return const Center(
                    child: CircularProgressIndicator(color: primary),
                  );
                }

                final raw = snapshot.data?.snapshot.value;
                final items = <Map<String, dynamic>>[];

                if (raw is Map) {
                  raw.forEach((key, value) {
                    if (value is Map) {
                      final notification = Map<String, dynamic>.from(value);

                      notification['notificationId'] =
                          notification['notificationId'] ?? key.toString();

                      items.add(notification);
                    }
                  });
                }

                items.sort((a, b) {
                  final aTime = _toDate(a['createdAt']);
                  final bTime = _toDate(b['createdAt']);

                  if (aTime != null && bTime != null) {
                    return bTime.compareTo(aTime);
                  }

                  return 0;
                });

                final unreadCount = items.where((item) {
                  return item['isRead'] != true && item['is_read'] != true;
                }).length;

                if (items.isEmpty) {
                  return const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.notifications_off_rounded,
                          size: 54,
                          color: textGrey,
                        ),
                        SizedBox(height: 12),
                        Text(
                          'No notifications yet',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: textDark,
                          ),
                        ),
                        SizedBox(height: 6),
                        Text(
                          'Updates for you will show here.',
                          style: TextStyle(color: textGrey),
                        ),
                      ],
                    ),
                  );
                }

                return Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                      child: Row(
                        children: [
                          const Text(
                            'Your updates',
                            style: TextStyle(
                              color: textDark,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const Spacer(),
                          if (unreadCount > 0) ...[
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: primary.withValues(alpha: 0.10),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                '$unreadCount unread',
                                style: const TextStyle(
                                  color: primary,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            TextButton.icon(
                              onPressed: () async {
                                await NotificationService.markAllAsRead(uid);
                              },
                              icon: const Icon(Icons.done_all_rounded, size: 16, color: primary),
                              label: const Text(
                                'Mark all read',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: primary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              style: TextButton.styleFrom(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    Expanded(
                      child: ListView.builder(
                        padding: const EdgeInsets.fromLTRB(18, 16, 18, 30),
                        itemCount: items.length,
                        itemBuilder: (context, index) {
                          final item = items[index];
                          final title = item['title']?.toString() ?? 'Update';
                          final body = (item['message'] ?? item['body'])?.toString() ?? '';
                          final type = item['type']?.toString();
                          final notificationId = item['notificationId']
                              .toString();
                          final time = _toDate(item['createdAt']);
                          final color = _getColor(type);
                          final isRead = item['isRead'] == true || item['is_read'] == true;

                          return Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            decoration: BoxDecoration(
                              color: isRead
                                  ? Colors.white
                                  : AppColors.primarySoft,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: isRead
                                    ? Colors.transparent
                                    : primary.withValues(alpha: 0.18),
                              ),
                              boxShadow: const [
                                BoxShadow(
                                  color: AppColors.cardShadow,
                                  blurRadius: 14,
                                  offset: Offset(0, 5),
                                ),
                              ],
                            ),
                            child: Material(
                              color: Colors.transparent,
                              child: InkWell(
                                borderRadius: BorderRadius.circular(18),
                                onTap: () async {
                                  try {
                                    if (!isRead) {
                                      await _markAsRead(uid, notificationId);
                                    }
                                  } catch (error) {
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(
                                        context,
                                      ).showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            'Could not update notification: $error',
                                          ),
                                        ),
                                      );
                                    }
                                    return;
                                  }

                                  if (context.mounted) {
                                    _navigateToTarget(context, type);
                                  }
                                },
                                child: Padding(
                                  padding: const EdgeInsets.all(16),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Container(
                                        width: 46,
                                        height: 46,
                                        decoration: BoxDecoration(
                                          color: color.withValues(alpha: 0.12),
                                          borderRadius: BorderRadius.circular(
                                            14,
                                          ),
                                        ),
                                        child: Icon(
                                          _getIcon(type),
                                          color: color,
                                          size: 23,
                                        ),
                                      ),
                                      const SizedBox(width: 14),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              title,
                                              style: TextStyle(
                                                fontWeight: isRead
                                                    ? FontWeight.w600
                                                    : FontWeight.bold,
                                                fontSize: 14.5,
                                                color: textDark,
                                              ),
                                            ),
                                            if (body.isNotEmpty) ...[
                                              const SizedBox(height: 4),
                                              Text(
                                                body,
                                                style: const TextStyle(
                                                  color: textGrey,
                                                  fontSize: 13,
                                                  height: 1.4,
                                                ),
                                              ),
                                            ],
                                            if (time != null) ...[
                                              const SizedBox(height: 8),
                                              Text(
                                                _formatTime(context, time),
                                                style: const TextStyle(
                                                  color: textGrey,
                                                  fontSize: 11,
                                                ),
                                              ),
                                            ],
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      if (!isRead)
                                        Container(
                                          width: 9,
                                          height: 9,
                                          margin: const EdgeInsets.only(top: 5),
                                          decoration: const BoxDecoration(
                                            color: primary,
                                            shape: BoxShape.circle,
                                          ),
                                        )
                                      else
                                        const Icon(
                                          Icons.arrow_forward_ios_rounded,
                                          size: 14,
                                          color: textGrey,
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _header(BuildContext context, String uid) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        12,
        MediaQuery.of(context).padding.top + 8,
        18,
        24,
      ),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [primary, primaryDark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(30)),
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(
              Icons.arrow_back_ios_new_rounded,
              color: Colors.white,
              size: 20,
            ),
          ),
          const Expanded(
            child: Text(
              'Notifications',
              style: TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
