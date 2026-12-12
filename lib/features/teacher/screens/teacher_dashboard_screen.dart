import 'package:flutter/material.dart';
import 'package:study_mate/Services/auth_service.dart';
import 'package:study_mate/core/theme/app_colors.dart';
import 'package:study_mate/core/utils/date_formatter.dart';
import 'package:study_mate/core/widgets/custom_card.dart';
import 'package:study_mate/data/department_data.dart';
import 'package:study_mate/data/dummy_data.dart';
import 'package:study_mate/features/academics/screens/academic_management_screen.dart';
import 'package:study_mate/features/auth/screens/login_screen.dart';
import 'package:study_mate/features/student/screens/notifications_screen.dart';
import 'package:study_mate/features/teacher/screens/add_assignment_screen.dart';
import 'package:study_mate/features/teacher/screens/add_class_screen.dart';
import 'package:study_mate/features/teacher/screens/add_course_screen.dart';
import 'package:study_mate/features/teacher/screens/add_quiz_screen.dart';
import 'package:study_mate/features/teacher/screens/teacher_assignments_screen.dart';
import 'package:study_mate/features/teacher/screens/teacher_attendance_screen.dart';
import 'package:study_mate/features/teacher/screens/teacher_classes_screen.dart';
import 'package:study_mate/features/teacher/screens/teacher_marks_screen.dart';
import 'package:study_mate/features/teacher/screens/teacher_notes_screen.dart';
import 'package:study_mate/features/teacher/screens/teacher_quizzes_screen.dart';
import 'package:study_mate/models/user_model.dart';
import 'package:study_mate/navigation/app_routes.dart';

class TeacherDashboard extends StatelessWidget {
  const TeacherDashboard({super.key});

  void _open(BuildContext context, Widget screen) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
  }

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

        final teacherName = user.name.isEmpty ? 'Teacher' : user.name;

        return Scaffold(
          backgroundColor: AppColors.teacherBackground,
          body: SingleChildScrollView(
            child: Column(
              children: [
                _header(context, user, teacherName),
                Transform.translate(
                  offset: const Offset(0, -36),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: _statsStrip(store, user.id),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _createContent(context),
                      const SizedBox(height: 28),
                      const Text(
                        'Your classroom',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: AppColors.teacherDark,
                        ),
                      ),
                      const SizedBox(height: 14),
                      _classroomTiles(context),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _header(BuildContext context, UserModel user, String teacherName) {
    final photoBytes = user.photoBytes;
    final hasPhoto = photoBytes != null && photoBytes.isNotEmpty;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(22, 0, 22, 72),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.teacherDark, AppColors.teacherDarkEnd],
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(40),
          bottomRight: Radius.circular(40),
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.only(top: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.pushNamed(
                      context,
                      AppRoutes.teacherProfile,
                    ),
                    child: CircleAvatar(
                      radius: 23,
                      backgroundColor: AppColors.surface,
                      backgroundImage:
                          hasPhoto ? MemoryImage(photoBytes) : null,
                      child: !hasPhoto
                          ? const Icon(
                              Icons.person_rounded,
                              color: AppColors.teacherDark,
                            )
                          : null,
                    ),
                  ),
                  const Spacer(),
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white12,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: IconButton(
                      tooltip: 'Notifications',
                      onPressed: () =>
                          _open(context, const NotificationsScreen()),
                      icon: const Icon(
                        Icons.notifications_none_rounded,
                        color: AppColors.surface,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white12,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: IconButton(
                      tooltip: 'Log out',
                      onPressed: () => _signOut(context),
                      icon: const Icon(
                        Icons.logout_rounded,
                        color: AppColors.surface,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 28),
              Text(
                '${DateFormatter.greeting()},',
                style: const TextStyle(color: Colors.white70, fontSize: 15),
              ),
              const SizedBox(height: 2),
              Text(
                teacherName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.surface,
                  fontSize: 30,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Here is what is happening in your classes.',
                style: TextStyle(color: Colors.white70, fontSize: 13.5),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _statsStrip(AppDataStore store, String teacherId) {
    final courseCount = store.coursesForTeacher(teacherId).length;
    final studentCount = store.students.length;
    final assignmentCount =
        store.assignments.where((a) => a.teacherId == teacherId).length;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.teacherDark.withValues(alpha: 0.10),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        children: [
          _stat('Courses', '$courseCount', AppColors.secondary),
          _divider(),
          _stat('Students', '$studentCount', AppColors.teal),
          _divider(),
          _stat('Assignments', '$assignmentCount', AppColors.coral),
        ],
      ),
    );
  }

  Widget _stat(String label, String value, Color color) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12.5,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _divider() {
    return Container(width: 1, height: 35, color: AppColors.border);
  }

  Widget _createContent(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _showCreateMenu(context),
        borderRadius: BorderRadius.circular(26),
        child: Ink(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(26),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [AppColors.coral, AppColors.coralEnd],
            ),
          ),
          child: const Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Create classroom content',
                      style: TextStyle(
                        color: AppColors.surface,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: 6),
                    Text(
                      'Create courses, assignments, quizzes and classes.',
                      style: TextStyle(
                        color: AppColors.surface,
                        fontSize: 13,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(width: 16),
              CircleAvatar(
                radius: 28,
                backgroundColor: AppColors.surface,
                child: Icon(Icons.add_rounded, color: AppColors.coral, size: 32),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showCreateMenu(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Create',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 18),
                _createOption(Icons.menu_book_rounded, 'Course', () {
                  Navigator.pop(sheetContext);
                  _open(context, const AddCourseScreen());
                }),
                _createOption(Icons.assignment_rounded, 'Assignment', () {
                  Navigator.pop(sheetContext);
                  _open(context, const AddAssignmentScreen());
                }),
                _createOption(Icons.quiz_rounded, 'Quiz', () {
                  Navigator.pop(sheetContext);
                  _open(context, const AddQuizScreen());
                }),
                _createOption(Icons.calendar_month_rounded, 'Class', () {
                  Navigator.pop(sheetContext);
                  _open(context, const AddClassScreen());
                }),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _createOption(IconData icon, String title, VoidCallback onTap) {
    return ListTile(
      onTap: onTap,
      leading: CircleAvatar(
        backgroundColor: AppColors.secondary.withValues(alpha: .1),
        child: Icon(icon, color: AppColors.secondary),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
      trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 15),
    );
  }

  Widget _classroomTiles(BuildContext context) {
    final items = [
      (
        icon: Icons.menu_book_rounded,
        title: 'My Courses',
        subtitle: 'Create and manage your courses',
        color: AppColors.secondary,
        onTap: () => Navigator.pushNamed(context, AppRoutes.teacherCourses),
      ),
      (
        icon: Icons.assignment_rounded,
        title: 'Assignments',
        subtitle: 'Create and review student work',
        color: AppColors.coral,
        onTap: () => _open(context, const TeacherAssignmentsScreen()),
      ),
      (
        icon: Icons.quiz_rounded,
        title: 'Quizzes',
        subtitle: 'Create and manage quizzes',
        color: AppColors.warning,
        onTap: () => _open(context, const TeacherQuizzesScreen()),
      ),
      (
        icon: Icons.fact_check_rounded,
        title: 'Attendance',
        subtitle: 'Record student attendance',
        color: AppColors.teal,
        onTap: () => _open(context, const TeacherAttendanceScreen()),
      ),
      (
        icon: Icons.grade_rounded,
        title: 'Marks',
        subtitle: 'Enter and manage student marks',
        color: AppColors.teacherDark,
        onTap: () => _open(context, const TeacherMarksScreen()),
      ),
      (
        icon: Icons.calendar_month_rounded,
        title: 'Classes',
        subtitle: 'Create and manage class schedules',
        color: AppColors.secondary,
        onTap: () => _open(context, const TeacherClassesScreen()),
      ),
      (
        icon: Icons.sticky_note_2_rounded,
        title: 'Notes',
        subtitle: 'Upload learning material',
        color: AppColors.teal,
        onTap: () => _open(context, const TeacherNotesScreen()),
      ),
      (
        icon: Icons.account_balance_rounded,
        title: 'Departments & Subjects',
        subtitle: 'Browse department semesters and subjects',
        color: AppColors.adminPrimary,
        onTap: () => _open(
          context,
          const AcademicManagementScreen(canManageOverride: false),
        ),
      ),
    ];

    return Column(
      children: items.map((item) {
        return AppCard(
          onTap: item.onTap,
          borderRadius: 20,
          hasShadow: false,
          borderColor: item.color.withValues(alpha: .18),
          child: Row(
            children: [
              IconBadge(icon: item.icon, color: item.color),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.teacherDark,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      item.subtitle,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.arrow_forward_ios_rounded,
                size: 15,
                color: AppColors.textSecondary,
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}
