import 'package:flutter/material.dart';
import 'package:study_mate/Services/notification_service.dart';
import 'package:study_mate/core/services/supabase_service.dart';
import 'package:study_mate/core/theme/app_colors.dart';
import 'package:study_mate/core/utils/date_formatter.dart';
import 'package:study_mate/core/widgets/custom_app_bar.dart';
import 'package:study_mate/core/widgets/empty_state.dart';
import 'package:study_mate/core/widgets/notification_tile.dart';
import 'package:study_mate/features/student/screens/assignments_screen.dart';
import 'package:study_mate/features/student/screens/attendance_screen.dart';
import 'package:study_mate/features/student/screens/marks_screen.dart';
import 'package:study_mate/features/student/screens/notes_screen.dart';
import 'package:study_mate/features/student/screens/quizzes_screen.dart';
import 'package:study_mate/features/student/screens/timetable_screen.dart';

class NotificationsScreen extends StatefulWidget {
  final Map<String, dynamic> profile;

  const NotificationsScreen({super.key, this.profile = const {}});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  late Future<List<Map<String, dynamic>>> _future;
  String? _userId;

  @override
  void initState() {
    super.initState();
    _userId = SupabaseService.currentUserId;
    _future = _load();
  }

  Future<List<Map<String, dynamic>>> _load() async {
    final uid = _userId;
    if (uid == null) return [];
    return NotificationService.getNotifications(uid);
  }

  Future<void> _refresh() async {
    setState(() => _future = _load());
    await _future;
  }

  IconData _getIcon(String? type) {
    return switch (type?.toLowerCase()) {
      'assignment' => Icons.assignment_rounded,
      'quiz' => Icons.quiz_rounded,
      'note' => Icons.sticky_note_2_rounded,
      'attendance' => Icons.fact_check_rounded,
      'class' => Icons.calendar_month_rounded,
      'mark' => Icons.grade_rounded,
      _ => Icons.notifications_active_rounded,
    };
  }

  Color _getColor(String? type) {
    return switch (type?.toLowerCase()) {
      'assignment' => AppColors.warning,
      'quiz' => AppColors.purple,
      'note' => AppColors.pink,
      'attendance' || 'mark' => AppColors.success,
      'class' => AppColors.sky,
      _ => AppColors.primary,
    };
  }

  void _navigateToTarget(BuildContext context, String? type) {
    final Widget? screen = switch (type?.toLowerCase()) {
      'assignment' => const AssignmentsScreen(),
      'note' => const NotesScreen(),
      'quiz' => const QuizzesScreen(),
      'attendance' => const AttendanceScreen(),
      'class' => TimetableScreen(profile: widget.profile),
      'mark' => const MarksScreen(),
      _ => null,
    };
    if (screen != null) {
      Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
    }
  }

  Future<void> _markAllRead() async {
    final uid = _userId;
    if (uid == null) return;
    try {
      await NotificationService.markAllAsRead(uid);
      await _refresh();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not update notifications: $error')),
        );
      }
    }
  }

  Future<void> _openNotification(Map<String, dynamic> row) async {
    final id = (row['id'] ?? '').toString();
    final type = row['type']?.toString();
    final isRead = row['is_read'] == true || row['isRead'] == true;
    if (!isRead && id.isNotEmpty) {
      try {
        await NotificationService.markNotificationRead(id);
        await _refresh();
      } catch (error) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Could not mark notification read: $error')),
          );
        }
      }
    }
    if (mounted) _navigateToTarget(context, type);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          const AppGradientHeader(title: 'Notifications'),
          Expanded(
            child: FutureBuilder<List<Map<String, dynamic>>>(
              future: _future,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return EmptyState(
                    icon: Icons.cloud_off_rounded,
                    title: 'Could not load notifications',
                    message: snapshot.error.toString(),
                    actionLabel: 'Retry',
                    onAction: _refresh,
                  );
                }

                final items = snapshot.data ?? const [];
                final unreadCount = items.where((row) {
                  return row['is_read'] != true && row['isRead'] != true;
                }).length;

                if (items.isEmpty) {
                  return const EmptyState(
                    icon: Icons.notifications_off_rounded,
                    title: 'No notifications yet',
                    message: 'Updates for you will show here.',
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
                              color: AppColors.textPrimary,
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
                                color: AppColors.primary.withValues(alpha: 0.10),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                '$unreadCount unread',
                                style: const TextStyle(
                                  color: AppColors.primary,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            TextButton.icon(
                              onPressed: _markAllRead,
                              icon: const Icon(
                                Icons.done_all_rounded,
                                size: 16,
                                color: AppColors.primary,
                              ),
                              label: const Text(
                                'Mark all read',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              style: TextButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    Expanded(
                      child: RefreshIndicator(
                        onRefresh: _refresh,
                        child: ListView.builder(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(18, 16, 18, 30),
                          itemCount: items.length,
                          itemBuilder: (context, index) {
                            final item = items[index];
                            final type = item['type']?.toString();
                            final date = DateFormatter.parse(
                                  item['created_at'] ?? item['createdAt'],
                                ) ??
                                DateTime.now();
                            final isRead =
                                item['is_read'] == true || item['isRead'] == true;

                            return NotificationTile(
                              title: (item['title'] ?? 'Update').toString(),
                              message: (item['message'] ?? '').toString(),
                              timeText: DateFormatter.shortDateWithTime(
                                context,
                                date,
                              ),
                              icon: _getIcon(type),
                              color: _getColor(type),
                              isRead: isRead,
                              onTap: () => _openNotification(item),
                            );
                          },
                        ),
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
}
