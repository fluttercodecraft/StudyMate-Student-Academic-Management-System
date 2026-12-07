import 'package:flutter/material.dart';
import 'package:study_mate/core/theme/app_colors.dart';
import 'package:study_mate/core/utils/date_formatter.dart';
import 'package:study_mate/core/widgets/custom_app_bar.dart';
import 'package:study_mate/core/widgets/empty_state.dart';
import 'package:study_mate/core/widgets/notification_tile.dart';
import 'package:study_mate/data/dummy_data.dart';
import 'package:study_mate/features/student/screens/assignments_screen.dart';
import 'package:study_mate/features/student/screens/attendance_screen.dart';
import 'package:study_mate/features/student/screens/marks_screen.dart';
import 'package:study_mate/features/student/screens/notes_screen.dart';
import 'package:study_mate/features/student/screens/quizzes_screen.dart';
import 'package:study_mate/features/student/screens/timetable_screen.dart';
import 'package:study_mate/services/notification_service.dart';

class NotificationsScreen extends StatelessWidget {
  final Map<String, dynamic> profile;

  const NotificationsScreen({super.key, this.profile = const {}});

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
      'class' => TimetableScreen(profile: profile),
      'mark' => const MarksScreen(),
      _ => null,
    };
    if (screen != null) {
      Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = AppDataStore.instance;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          const AppGradientHeader(title: 'Notifications'),
          Expanded(
            child: AnimatedBuilder(
              animation: store,
              builder: (context, _) {
                final uid = store.currentUser?.id;
                if (uid == null) {
                  return const Center(
                    child: Text('Please log in to view notifications.'),
                  );
                }

                final items = store.notificationsForUser(uid);
                final unreadCount = items.where((item) => !item.isRead).length;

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
                                color:
                                    AppColors.primary.withValues(alpha: 0.10),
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
                              onPressed: () =>
                                  NotificationService.markAllAsRead(uid),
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
                      child: ListView.builder(
                        padding: const EdgeInsets.fromLTRB(18, 16, 18, 30),
                        itemCount: items.length,
                        itemBuilder: (context, index) {
                          final item = items[index];
                          final color = _getColor(item.type);

                          return NotificationTile(
                            title: item.title.isEmpty ? 'Update' : item.title,
                            message: item.message,
                            timeText: DateFormatter.shortDateWithTime(
                              context,
                              item.createdAt,
                            ),
                            icon: _getIcon(item.type),
                            color: color,
                            isRead: item.isRead,
                            onTap: () {
                              if (!item.isRead) {
                                store.markNotificationRead(item.id);
                              }
                              _navigateToTarget(context, item.type);
                            },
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
}
