import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:study_mate/Services/auth_service.dart';
import 'package:study_mate/core/theme/app_colors.dart';
import 'package:study_mate/core/utils/date_formatter.dart';
import 'package:study_mate/core/utils/file_helper.dart';
import 'package:study_mate/core/widgets/academic_picker.dart';
import 'package:study_mate/core/widgets/custom_button.dart';
import 'package:study_mate/core/widgets/custom_card.dart';
import 'package:study_mate/core/widgets/empty_state.dart';
import 'package:study_mate/data/department_data.dart';
import 'package:study_mate/data/dummy_data.dart';
import 'package:study_mate/features/academics/screens/academic_management_screen.dart';
import 'package:study_mate/features/auth/screens/login_screen.dart';
import 'package:study_mate/features/student/screens/assignments_screen.dart';
import 'package:study_mate/features/student/screens/attendance_screen.dart';
import 'package:study_mate/features/student/screens/courses_screen.dart';
import 'package:study_mate/features/student/screens/marks_screen.dart';
import 'package:study_mate/features/student/screens/notifications_screen.dart';
import 'package:study_mate/features/student/screens/quizzes_screen.dart';
import 'package:study_mate/features/student/screens/timetable_screen.dart';
import 'package:study_mate/models/user_model.dart';
import 'package:study_mate/navigation/app_routes.dart';

class StudentDashboardScreen extends StatelessWidget {
  const StudentDashboardScreen({super.key});

  Future<void> _signOut(BuildContext context) async {
    try {
      await AuthService().signOut();
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Logout failed. Please try again.')),
      );
      return;
    }

    AppDataStore.instance.logout();
    if (!context.mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = AppDataStore.instance;

    return AnimatedBuilder(
      animation: Listenable.merge([store, DepartmentData.instance]),
      builder: (context, _) {
        final user = store.currentUser;
        if (user == null) {
          return const Scaffold(
            body: Center(child: Text('Please log in again.')),
          );
        }

        final name = user.name.isEmpty ? 'Student' : user.name;
        final email = user.email.isEmpty ? 'No email' : user.email;
        final photoBytes = user.photoBytes;

        return Scaffold(
          backgroundColor: AppColors.background,
          body: RefreshIndicator(
            color: AppColors.primary,
            onRefresh: () async {},
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: Column(
                children: [
                  _header(context, store, name, photoBytes, user),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 22, 18, 30),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (!hasAcademicUser(user)) ...[
                          _academicCard(context),
                          const SizedBox(height: 22),
                        ] else ...[
                          _academicChip(user),
                          const SizedBox(height: 18),
                        ],
                        const SectionHeader(title: 'Study Tools'),
                        _studyTools(context),
                        const SizedBox(height: 26),
                        const SectionHeader(title: "Today's Classes"),
                        _todayClasses(context, store, user),
                        const SizedBox(height: 26),
                        const SectionHeader(title: 'Upcoming Assignments'),
                        _assignments(store),
                        const SizedBox(height: 26),
                        const SectionHeader(title: 'Quizzes'),
                        _quizzes(store),
                        const SizedBox(height: 26),
                        _accountCard(context, name, email, photoBytes),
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
    AppDataStore store,
    String name,
    Uint8List? photoBytes,
    UserModel user,
  ) {
    final hasPhoto = photoBytes != null && photoBytes.isNotEmpty;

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
                    backgroundImage: hasPhoto ? MemoryImage(photoBytes) : null,
                    child: !hasPhoto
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
                          NotificationsScreen(profile: user.toAcademicMap()),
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
                child: StatTile(
                  icon: Icons.menu_book_rounded,
                  value: '${store.courses.length}',
                  label: 'Courses',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: StatTile(
                  icon: Icons.assignment_rounded,
                  value: '${store.assignments.length}',
                  label: 'Assignments',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: StatTile(
                  icon: Icons.quiz_rounded,
                  value: '${store.quizzes.length}',
                  label: 'Quizzes',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _studyTools(BuildContext context) {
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
          MaterialPageRoute(builder: (_) => const TimetableScreen()),
        ),
      ),
      _Tool(
        Icons.sticky_note_2_rounded,
        'Notes',
        AppColors.pink,
        AppColors.pinkLight,
        () => Navigator.pushNamed(context, AppRoutes.studentNotes),
      ),
      _Tool(
        Icons.account_balance_rounded,
        'Academics',
        AppColors.adminPrimary,
        AppColors.adminLight,
        () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) =>
                const AcademicManagementScreen(canManageOverride: false),
          ),
        ),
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

  Widget _todayClasses(
    BuildContext context,
    AppDataStore store,
    UserModel user,
  ) {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day);
    final end = DateTime(now.year, now.month, now.day + 1);

    final items = store.classes.where((c) {
      return !c.startAt.isBefore(start) &&
          c.startAt.isBefore(end) &&
          matchesAcademicFields(
            department: c.department,
            semester: c.semester,
            section: c.section,
            student: user,
          );
    }).toList()
      ..sort((a, b) => a.startAt.compareTo(b.startAt));

    if (items.isEmpty) {
      return const EmptyState(
        compact: true,
        icon: Icons.free_breakfast_rounded,
        title: 'No classes scheduled today.',
      );
    }

    return Column(
      children: items.map((item) {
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
                      item.subject.isEmpty ? 'Class' : item.subject,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      [
                        if (item.teacher.isNotEmpty) item.teacher,
                        if (item.room.isNotEmpty) 'Room ${item.room}',
                      ].join('  •  '),
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
              ),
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
                  '${TimeOfDay.fromDateTime(item.startAt).format(context)}\n'
                  '${TimeOfDay.fromDateTime(item.endAt).format(context)}',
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
  }

  Widget _assignments(AppDataStore store) {
    final now = DateTime.now();
    final items = store.assignments
        .where((a) => !a.dueDate.isBefore(now))
        .toList()
      ..sort((a, b) => a.dueDate.compareTo(b.dueDate));

    if (items.isEmpty) {
      return const EmptyState(
        compact: true,
        icon: Icons.task_alt_rounded,
        title: 'No upcoming assignments.',
      );
    }

    return Column(
      children: items.take(10).map((item) {
        return _summaryTile(
          icon: Icons.assignment_rounded,
          color: AppColors.warning,
          bg: AppColors.warningLight,
          title: item.title.isEmpty ? 'Assignment' : item.title,
          subtitle: item.courseName,
          trailing: Column(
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
                DateFormatter.shortDate(item.dueDate),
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
  }

  Widget _quizzes(AppDataStore store) {
    final now = DateTime.now();
    final items = store.quizzes.where((q) => !q.date.isBefore(now)).toList()
      ..sort((a, b) => a.date.compareTo(b.date));

    if (items.isEmpty) {
      return const EmptyState(
        compact: true,
        icon: Icons.lightbulb_outline_rounded,
        title: 'No upcoming quizzes.',
      );
    }

    return Column(
      children: items.take(10).map((item) {
        return _summaryTile(
          icon: Icons.quiz_rounded,
          color: AppColors.purple,
          bg: AppColors.purpleLight,
          title: item.title.isEmpty ? 'Quiz' : item.title,
          subtitle: item.courseName,
          trailing: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${item.questionCount} Questions',
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 10.5,
                ),
              ),
              Text(
                '${item.durationMinutes} min',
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

  Widget _academicChip(UserModel user) {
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
              Academic.label(user),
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

  Widget _academicCard(BuildContext context) {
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
            onPressed: () => _openAcademicSheet(context),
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

  void _openAcademicSheet(BuildContext context) {
    String? department;
    int? semester;
    String? section;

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
                  onPressed:
                      department == null || semester == null || section == null
                          ? null
                          : () {
                              AppDataStore.instance.updateCurrentUser(
                                department: department,
                                semester: semester,
                                section: section,
                              );
                              Navigator.pop(sheetContext);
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
    Uint8List? photoBytes,
  ) {
    final hasPhoto = photoBytes != null && photoBytes.isNotEmpty;

    return AppCard(
      padding: const EdgeInsets.all(14),
      margin: EdgeInsets.zero,
      child: Row(
        children: [
          CircleAvatar(
            radius: 23,
            backgroundColor: AppColors.primaryLight,
            backgroundImage: hasPhoto ? MemoryImage(photoBytes) : null,
            child: !hasPhoto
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
