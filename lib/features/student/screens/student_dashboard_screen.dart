import 'package:flutter/material.dart';
import 'package:study_mate/core/services/supabase_auth_compat.dart';
import 'package:study_mate/core/services/supabase_database.dart';
import 'package:study_mate/core/theme/app_colors.dart';
import 'package:study_mate/core/utils/date_formatter.dart';
import 'package:study_mate/core/utils/file_helper.dart';
import 'package:study_mate/core/utils/ui_helper.dart';
import 'package:study_mate/core/widgets/academic_picker.dart';
import 'package:study_mate/core/widgets/custom_button.dart';
import 'package:study_mate/core/widgets/custom_card.dart';
import 'package:study_mate/core/widgets/empty_state.dart';
import 'package:study_mate/features/auth/screens/login_screen.dart';
import 'package:study_mate/features/student/screens/assignments_screen.dart';
import 'package:study_mate/features/student/screens/attendance_screen.dart';
import 'package:study_mate/features/student/screens/courses_screen.dart';
import 'package:study_mate/features/student/screens/marks_screen.dart';
import 'package:study_mate/features/student/screens/notifications_screen.dart';
import 'package:study_mate/features/student/screens/quizzes_screen.dart';
import 'package:study_mate/features/student/screens/timetable_screen.dart';
import 'package:study_mate/navigation/app_routes.dart';

class StudentDashboardScreen extends StatelessWidget {
  const StudentDashboardScreen({super.key});

  Stream<List<Map<String, dynamic>>> _list(String node) {
    return SupabaseDatabase.instance.ref(node).onValue.map((event) {
      final value = event.snapshot.value;
      final output = <Map<String, dynamic>>[];

      if (value is Map) {
        value.forEach((_, item) {
          if (item is Map) output.add(Map<String, dynamic>.from(item));
        });
      }
      return output;
    });
  }

  List<Map<String, dynamic>> _sorted(
    List<Map<String, dynamic>> items,
    String field, {
    DateTime? from,
    DateTime? to,
    bool upcomingOnly = false,
    int limit = 10,
  }) {
    final now = DateTime.now();

    final filtered = items.where((item) {
      final date = DateFormatter.parse(item[field]);
      if (from != null && to != null) {
        return date != null && !date.isBefore(from) && date.isBefore(to);
      }
      if (upcomingOnly) return date == null || !date.isBefore(now);
      return true;
    }).toList();

    filtered.sort((a, b) {
      final first = DateFormatter.parse(a[field]);
      final second = DateFormatter.parse(b[field]);
      if (first == null && second == null) return 0;
      if (first == null) return 1;
      if (second == null) return -1;
      return first.compareTo(second);
    });

    return filtered.take(limit).toList();
  }

  Future<void> _signOut(BuildContext context) async {
    await SupabaseAuthCompat.instance.signOut();
    if (!context.mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = SupabaseAuthCompat.instance.currentUser;
    if (user == null) {
      return const Scaffold(body: Center(child: Text('Please log in again.')));
    }

    return StreamBuilder<DatabaseEvent>(
      stream: SupabaseDatabase.instance.ref('users/${user.uid}').onValue,
      builder: (context, snapshot) {
        final raw = snapshot.data?.snapshot.value;
        final data = raw is Map
            ? Map<String, dynamic>.from(raw)
            : <String, dynamic>{};

        final name = (data['name'] ?? user.displayName ?? 'Student').toString();
        final email = (data['email'] ?? user.email ?? 'No email').toString();
        final photoUrl = (data['profileImageUrl'] ?? '').toString();

        return Scaffold(
          backgroundColor: AppColors.background,
          body: RefreshIndicator(
            color: AppColors.primary,
            onRefresh: () async {
              await SupabaseDatabase.instance.ref('users/${user.uid}').get();
            },
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: Column(
                children: [
                  _header(context, user.uid, name, photoUrl, data),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 22, 18, 30),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (!hasAcademicProfile(data)) ...[
                          _academicCard(context, user.uid),
                          const SizedBox(height: 22),
                        ] else ...[
                          _academicChip(data),
                          const SizedBox(height: 18),
                        ],
                        const SectionHeader(title: 'Study Tools'),
                        _studyTools(context, data),
                        const SizedBox(height: 26),
                        const SectionHeader(title: "Today's Classes"),
                        _todayClasses(data),
                        const SizedBox(height: 26),
                        const SectionHeader(title: 'Upcoming Assignments'),
                        _assignments(),
                        const SizedBox(height: 26),
                        const SectionHeader(title: 'Quizzes'),
                        _quizzes(),
                        const SizedBox(height: 26),
                        _accountCard(context, name, email, photoUrl),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _header(
    BuildContext context,
    String uid,
    String name,
    String photoUrl,
    Map<String, dynamic> profileData,
  ) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        20,
        MediaQuery.of(context).padding.top + 16,
        20,
        24,
      ),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.primary, AppColors.primaryDark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(30)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              GestureDetector(
                onTap: () =>
                    Navigator.pushNamed(context, AppRoutes.studentProfile),
                child: Container(
                  padding: const EdgeInsets.all(2.5),
                  decoration: const BoxDecoration(
                    color: AppColors.surface,
                    shape: BoxShape.circle,
                  ),
                  child: CircleAvatar(
                    radius: 24,
                    backgroundColor: AppColors.primaryLight,
                    backgroundImage:
                        photoUrl.isNotEmpty ? NetworkImage(photoUrl) : null,
                    child: photoUrl.isEmpty
                        ? Text(
                            FileHelper.firstInitial(name, fallback: 'S'),
                            style: const TextStyle(
                              color: AppColors.primary,
                              fontWeight: FontWeight.bold,
                              fontSize: 18,
                            ),
                          )
                        : null,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      DateFormatter.greeting(),
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.surface,
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              Material(
                color: Colors.white24,
                shape: const CircleBorder(),
                child: IconButton(
                  tooltip: 'Notifications',
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          NotificationsScreen(profile: profileData),
                    ),
                  ),
                  icon: const Icon(
                    Icons.notifications_none_rounded,
                    color: AppColors.surface,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Material(
                color: Colors.white24,
                shape: const CircleBorder(),
                child: IconButton(
                  tooltip: 'Log out',
                  onPressed: () => _signOut(context),
                  icon: const Icon(Icons.logout, color: AppColors.surface),
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          const Text(
            'Stay organized and\nkeep learning 🚀',
            style: TextStyle(
              color: AppColors.surface,
              fontSize: 22,
              height: 1.3,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: _countTile(
                  'courses',
                  Icons.menu_book_rounded,
                  'Courses',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _countTile(
                  'assignments',
                  Icons.assignment_rounded,
                  'Assignments',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _countTile('quizzes', Icons.quiz_rounded, 'Quizzes'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _countTile(String node, IconData icon, String label) {
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: _list(node),
      builder: (_, snapshot) {
        return StatTile(
          icon: icon,
          value: '${snapshot.data?.length ?? 0}',
          label: label,
        );
      },
    );
  }

  Widget _studyTools(BuildContext context, Map<String, dynamic> profile) {
    final tools = <_Tool>[
      _Tool(
        Icons.menu_book_rounded,
        'Courses',
        AppColors.primary,
        AppColors.primaryLight,
        () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const CoursesScreen()),
        ),
      ),
      _Tool(
        Icons.assignment_rounded,
        'Assignments',
        AppColors.warning,
        AppColors.warningLight,
        () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const AssignmentsScreen()),
        ),
      ),
      _Tool(
        Icons.quiz_rounded,
        'Quizzes',
        AppColors.purple,
        AppColors.purpleLight,
        () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const QuizzesScreen()),
        ),
      ),
      _Tool(
        Icons.fact_check_rounded,
        'Attendance',
        AppColors.success,
        AppColors.successLight,
        () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const AttendanceScreen()),
        ),
      ),
      _Tool(
        Icons.bar_chart_rounded,
        'Marks',
        AppColors.error,
        AppColors.errorLight,
        () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const MarksScreen()),
        ),
      ),
      _Tool(
        Icons.calendar_month_rounded,
        'Timetable',
        AppColors.sky,
        AppColors.skyLight,
        () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => TimetableScreen(profile: profile)),
        ),
      ),
      _Tool(
        Icons.sticky_note_2_rounded,
        'Notes',
        AppColors.pink,
        AppColors.pinkLight,
        () => Navigator.pushNamed(context, AppRoutes.studentNotes),
      ),
    ];

    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 4,
      mainAxisSpacing: 14,
      crossAxisSpacing: 10,
      childAspectRatio: .78,
      children: tools.map(_toolItem).toList(),
    );
  }

  Widget _toolItem(_Tool tool) {
    return GestureDetector(
      onTap: tool.onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
        children: [
          IconBadge(
            icon: tool.icon,
            color: tool.color,
            backgroundColor: tool.bg,
            size: 58,
            iconSize: 28,
            radius: 18,
          ),
          const SizedBox(height: 7),
          Text(
            tool.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _todayClasses(Map<String, dynamic> profile) {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day);
    final end = DateTime(now.year, now.month, now.day + 1);

    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: _list('classes'),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const EmptyState(
            compact: true,
            icon: Icons.error_outline_rounded,
            title: "Could not load today's classes.",
          );
        }
        if (!snapshot.hasData) return const LoadingState(asCard: true);

        final items = _sorted(
          snapshot.data!
              .where((item) => matchesAcademic(item, profile))
              .toList(),
          'startAt',
          from: start,
          to: end,
          limit: 50,
        );

        if (items.isEmpty) {
          return const EmptyState(
            compact: true,
            icon: Icons.free_breakfast_rounded,
            title: 'No classes scheduled today.',
          );
        }

        return Column(
          children: items.map((item) {
            final subject = (item['subject'] ?? 'Class').toString();
            final teacher = (item['teacher'] ?? '').toString();
            final room = (item['room'] ?? '').toString();
            final startTime = DateFormatter.parse(item['startAt']);
            final endTime = DateFormatter.parse(item['endAt']);

            return AppCard(
              padding: const EdgeInsets.all(14),
              margin: const EdgeInsets.only(bottom: 10),
              child: Row(
                children: [
                  Container(
                    width: 4,
                    height: 46,
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          subject,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          [
                            if (teacher.isNotEmpty) teacher,
                            if (room.isNotEmpty) 'Room $room',
                          ].join('  •  '),
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 11.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (startTime != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primaryLight,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        endTime == null
                            ? TimeOfDay.fromDateTime(startTime).format(context)
                            : '${TimeOfDay.fromDateTime(startTime).format(context)}\n'
                                '${TimeOfDay.fromDateTime(endTime).format(context)}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontSize: 10.5,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                ],
              ),
            );
          }).toList(),
        );
      },
    );
  }

  Widget _assignments() {
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: _list('assignments'),
      builder: (_, snapshot) {
        if (snapshot.hasError) {
          return const EmptyState(
            compact: true,
            icon: Icons.error_outline_rounded,
            title: 'Could not load assignments.',
          );
        }
        if (!snapshot.hasData) return const LoadingState(asCard: true);

        final items = _sorted(snapshot.data!, 'dueDate', upcomingOnly: true);
        if (items.isEmpty) {
          return const EmptyState(
            compact: true,
            icon: Icons.task_alt_rounded,
            title: 'No upcoming assignments.',
          );
        }

        return Column(
          children: items.map((item) {
            final dueDate = DateFormatter.parse(item['dueDate']);
            return _summaryTile(
              icon: Icons.assignment_rounded,
              color: AppColors.warning,
              bg: AppColors.warningLight,
              title: (item['title'] ?? 'Assignment').toString(),
              subtitle: (item['courseName'] ?? '').toString(),
              trailing: dueDate == null
                  ? null
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        const Text(
                          'Due',
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 10,
                          ),
                        ),
                        Text(
                          DateFormatter.shortDate(dueDate),
                          style: const TextStyle(
                            color: AppColors.warningDark,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
            );
          }).toList(),
        );
      },
    );
  }

  Widget _quizzes() {
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: _list('quizzes'),
      builder: (_, snapshot) {
        if (snapshot.hasError) {
          return const EmptyState(
            compact: true,
            icon: Icons.error_outline_rounded,
            title: 'Could not load quizzes.',
          );
        }
        if (!snapshot.hasData) return const LoadingState(asCard: true);

        final items = _sorted(snapshot.data!, 'date', upcomingOnly: true);
        if (items.isEmpty) {
          return const EmptyState(
            compact: true,
            icon: Icons.lightbulb_outline_rounded,
            title: 'No upcoming quizzes.',
          );
        }

        return Column(
          children: items.map((item) {
            final questionCount = item['questionCount'];
            final duration = item['durationMinutes'];
            return _summaryTile(
              icon: Icons.quiz_rounded,
              color: AppColors.purple,
              bg: AppColors.purpleLight,
              title: (item['title'] ?? 'Quiz').toString(),
              subtitle: (item['courseName'] ?? '').toString(),
              trailing: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  if (questionCount != null)
                    Text(
                      '$questionCount Questions',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 10.5,
                      ),
                    ),
                  if (duration != null)
                    Text(
                      '$duration min',
                      style: const TextStyle(
                        color: AppColors.purpleDark,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                ],
              ),
            );
          }).toList(),
        );
      },
    );
  }

  Widget _summaryTile({
    required IconData icon,
    required Color color,
    required Color bg,
    required String title,
    required String subtitle,
    Widget? trailing,
  }) {
    return AppCard(
      padding: const EdgeInsets.all(14),
      margin: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          IconBadge(
            icon: icon,
            color: color,
            backgroundColor: bg,
            size: 46,
            iconSize: 23,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13.5,
                  ),
                ),
                if (subtitle.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 11.5,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }

  Widget _academicChip(Map<String, dynamic> data) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          const Icon(Icons.school_rounded, color: AppColors.primary, size: 19),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              Academic.label(data),
              style: const TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.w600,
                fontSize: 12.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _academicCard(BuildContext context, String uid) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.warningLight,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.info_outline_rounded,
            color: AppColors.warningDark,
            size: 26,
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Complete your profile',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: AppColors.warningText,
                  ),
                ),
                SizedBox(height: 3),
                Text(
                  'Add your department, semester and section to see your classes.',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.warningText,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          ElevatedButton(
            onPressed: () => _openAcademicSheet(context, uid),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.warningDark,
              foregroundColor: AppColors.surface,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  void _openAcademicSheet(BuildContext context, String uid) {
    String? department;
    int? semester;
    String? section;
    var saving = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => StatefulBuilder(
        builder: (ctx, setSheet) => Container(
          padding: EdgeInsets.fromLTRB(
            22,
            22,
            22,
            MediaQuery.of(ctx).viewInsets.bottom + 22,
          ),
          decoration: const BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
          ),
          child: SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Your class',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Pick the department, semester and section you study in.',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12.5,
                  ),
                ),
                const SizedBox(height: 18),
                AcademicPicker(
                  department: department,
                  semester: semester,
                  section: section,
                  onDepartment: (value) => setSheet(() => department = value),
                  onSemester: (value) => setSheet(() => semester = value),
                  onSection: (value) => setSheet(() => section = value),
                ),
                const SizedBox(height: 20),
                AppButton(
                  label: 'Save',
                  height: 50,
                  borderRadius: 14,
                  isLoading: saving,
                  onPressed:
                      department == null || semester == null || section == null
                          ? null
                          : () async {
                              setSheet(() => saving = true);
                              try {
                                await SupabaseDatabase.instance
                                    .ref('users/$uid')
                                    .update({
                                  'department': department,
                                  'semester': semester,
                                  'section': section,
                                });
                                if (sheetContext.mounted) {
                                  Navigator.pop(sheetContext);
                                }
                              } catch (error) {
                                setSheet(() => saving = false);
                                if (ctx.mounted) {
                                  UiHelper.showSnackBar(
                                    ctx,
                                    'Could not save: $error',
                                  );
                                }
                              }
                            },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _accountCard(
    BuildContext context,
    String name,
    String email,
    String photoUrl,
  ) {
    return AppCard(
      padding: const EdgeInsets.all(14),
      margin: EdgeInsets.zero,
      child: Row(
        children: [
          CircleAvatar(
            radius: 23,
            backgroundColor: AppColors.primaryLight,
            backgroundImage:
                photoUrl.isNotEmpty ? NetworkImage(photoUrl) : null,
            child: photoUrl.isEmpty
                ? Text(
                    FileHelper.firstInitial(name, fallback: 'S'),
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  )
                : null,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 3),
                Text(
                  email,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          Material(
            color: AppColors.errorLight,
            borderRadius: BorderRadius.circular(12),
            child: IconButton(
              tooltip: 'Log out',
              onPressed: () => _signOut(context),
              icon: const Icon(Icons.logout_rounded, color: AppColors.error),
            ),
          ),
        ],
      ),
    );
  }
}

class _Tool {
  final IconData icon;
  final String title;
  final Color color;
  final Color bg;
  final VoidCallback onTap;

  const _Tool(this.icon, this.title, this.color, this.bg, this.onTap);
}
