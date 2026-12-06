import 'package:flutter/material.dart';
import 'package:study_mate/core/services/supabase_auth_compat.dart';
import 'package:study_mate/core/services/supabase_database.dart';
import 'package:study_mate/core/services/supabase_service.dart';
import 'package:study_mate/core/theme/app_colors.dart';
import 'package:study_mate/core/utils/file_helper.dart';
import 'package:study_mate/core/utils/ui_helper.dart';
import 'package:study_mate/core/widgets/custom_card.dart';
import 'package:study_mate/core/widgets/empty_state.dart';
import 'package:study_mate/features/student/screens/assignments_screen.dart';
import 'package:study_mate/features/student/screens/notes_screen.dart';
import 'package:study_mate/features/student/screens/quizzes_screen.dart';

class CourseDetailsScreen extends StatefulWidget {
  final String courseId;

  const CourseDetailsScreen({super.key, required this.courseId});

  @override
  State<CourseDetailsScreen> createState() => _CourseDetailsScreenState();
}

class _CourseDetailsScreenState extends State<CourseDetailsScreen> {
  bool _isEnrolled = false;
  bool _enrolling = false;

  @override
  void initState() {
    super.initState();
    _checkEnrollment();
  }

  Future<void> _checkEnrollment() async {
    final user = SupabaseAuthCompat.instance.currentUser;
    if (user == null) return;

    try {
      final rows = await SupabaseService.client
          .from('enrollments')
          .select()
          .or('courseId.eq.${widget.courseId},course_id.eq.${widget.courseId}')
          .or('studentId.eq.${user.uid},student_id.eq.${user.uid}');

      if (mounted) setState(() => _isEnrolled = rows.isNotEmpty);
    } catch (_) {}
  }

  Future<void> _toggleEnrollment(String courseName) async {
    final user = SupabaseAuthCompat.instance.currentUser;
    if (user == null) {
      UiHelper.showSnackBar(context, 'Please log in again.');
      return;
    }

    setState(() => _enrolling = true);

    try {
      if (_isEnrolled) {
        await SupabaseService.client
            .from('enrollments')
            .delete()
            .or('courseId.eq.${widget.courseId},course_id.eq.${widget.courseId}')
            .or('studentId.eq.${user.uid},student_id.eq.${user.uid}');

        if (!mounted) return;
        setState(() {
          _isEnrolled = false;
          _enrolling = false;
        });
        UiHelper.showSnackBar(context, 'Unenrolled from $courseName.');
      } else {
        final enrollmentId = 'enr_${widget.courseId}_${user.uid}';
        await SupabaseService.client.from('enrollments').upsert({
          'id': enrollmentId,
          'courseId': widget.courseId,
          'course_id': widget.courseId,
          'studentId': user.uid,
          'student_id': user.uid,
          'enrolledAt': DateTime.now().toIso8601String(),
          'enrolled_at': DateTime.now().toIso8601String(),
        });

        if (!mounted) return;
        setState(() {
          _isEnrolled = true;
          _enrolling = false;
        });
        UiHelper.showSnackBar(
          context,
          'Enrolled in $courseName successfully!',
          isSuccess: true,
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _enrolling = false);
      UiHelper.showSnackBar(
        context,
        'Enrollment action failed: $e',
        isSuccess: false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final ref = SupabaseDatabase.instance.ref('courses/${widget.courseId}');

    return Scaffold(
      backgroundColor: AppColors.background,
      body: StreamBuilder<DatabaseEvent>(
        stream: ref.onValue,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const LoadingState();
          }

          if (snapshot.hasError) {
            return _errorBody(
              context,
              'Unable to load course.\n${snapshot.error}',
            );
          }

          final value = snapshot.data?.snapshot.value;
          if (value is! Map) {
            return _errorBody(context, 'This course no longer exists.');
          }

          final course = Map<String, dynamic>.from(value);
          final name = (course['courseName'] ?? 'Unnamed Course').toString();
          final code = (course['courseCode'] ?? 'No Code').toString();
          final description =
              (course['description'] ?? 'No description available.').toString();
          final teacher = (course['teacherName'] ?? 'Teacher').toString();

          return SingleChildScrollView(
            child: Column(
              children: [
                _header(context, name, code),
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 20, 18, 30),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppCard(
                        margin: const EdgeInsets.only(bottom: 20),
                        child: Row(
                          children: [
                            IconBadge(
                              icon: _isEnrolled
                                  ? Icons.verified_rounded
                                  : Icons.school_rounded,
                              color: _isEnrolled
                                  ? AppColors.success
                                  : AppColors.primary,
                              backgroundColor: _isEnrolled
                                  ? AppColors.successLight
                                  : AppColors.primaryLight,
                              size: 44,
                              radius: 12,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _isEnrolled
                                        ? 'Currently Enrolled'
                                        : 'Not Enrolled',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                      color: _isEnrolled
                                          ? AppColors.success
                                          : AppColors.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    _isEnrolled
                                        ? 'You have access to all course materials'
                                        : 'Enroll to access all materials & tasks',
                                    style: const TextStyle(
                                      color: AppColors.textSecondary,
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            ElevatedButton(
                              onPressed: _enrolling
                                  ? null
                                  : () => _toggleEnrollment(name),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: _isEnrolled
                                    ? AppColors.error
                                    : AppColors.primary,
                                foregroundColor: AppColors.surface,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 8,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: _enrolling
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: AppColors.surface,
                                      ),
                                    )
                                  : Text(
                                      _isEnrolled ? 'Unenroll' : 'Enroll',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13,
                                      ),
                                    ),
                            ),
                          ],
                        ),
                      ),
                      const SectionHeader(title: 'About this course'),
                      AppCard(
                        margin: const EdgeInsets.only(bottom: 24),
                        child: SizedBox(
                          width: double.infinity,
                          child: Text(
                            description,
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 13.5,
                              height: 1.6,
                            ),
                          ),
                        ),
                      ),
                      const SectionHeader(title: 'Instructor'),
                      AppCard(
                        padding: const EdgeInsets.all(14),
                        margin: const EdgeInsets.only(bottom: 24),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 24,
                              backgroundColor: AppColors.primaryLight,
                              child: Text(
                                FileHelper.firstInitial(teacher, fallback: 'T'),
                                style: const TextStyle(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 18,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    teacher,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14.5,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  const Text(
                                    'Course Teacher',
                                    style: TextStyle(
                                      color: AppColors.textSecondary,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SectionHeader(title: 'Course Content'),
                      Row(
                        children: [
                          Expanded(
                            child: _contentTile(
                              context,
                              icon: Icons.assignment_rounded,
                              label: 'Assignments',
                              color: AppColors.warning,
                              bg: AppColors.warningLight,
                              screen: const AssignmentsScreen(),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _contentTile(
                              context,
                              icon: Icons.quiz_rounded,
                              label: 'Quizzes',
                              color: AppColors.purple,
                              bg: AppColors.purpleLight,
                              screen: const QuizzesScreen(),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _contentTile(
                              context,
                              icon: Icons.folder_rounded,
                              label: 'Materials',
                              color: AppColors.success,
                              bg: AppColors.successLight,
                              screen: const NotesScreen(),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _header(BuildContext context, String name, String code) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        12,
        MediaQuery.of(context).padding.top + 8,
        20,
        28,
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
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(
              Icons.arrow_back_ios_new_rounded,
              color: AppColors.surface,
              size: 20,
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(left: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const IconBadge(
                  icon: Icons.menu_book_rounded,
                  color: AppColors.surface,
                  backgroundColor: Colors.white24,
                  size: 58,
                  iconSize: 30,
                  radius: 17,
                ),
                const SizedBox(height: 16),
                Text(
                  name,
                  style: const TextStyle(
                    color: AppColors.surface,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    code,
                    style: const TextStyle(
                      color: AppColors.surface,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _contentTile(
    BuildContext context, {
    required IconData icon,
    required String label,
    required Color color,
    required Color bg,
    required Widget screen,
  }) {
    return AppCard(
      padding: const EdgeInsets.symmetric(vertical: 16),
      margin: EdgeInsets.zero,
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => screen),
      ),
      child: Column(
        children: [
          IconBadge(
            icon: icon,
            color: color,
            backgroundColor: bg,
            size: 48,
            iconSize: 25,
            radius: 15,
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 2),
          const Text(
            'Open',
            style: TextStyle(
              color: AppColors.primary,
              fontSize: 10,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _errorBody(BuildContext context, String text) {
    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.arrow_back_ios_new_rounded),
          ),
          Expanded(
            child: EmptyState(
              icon: Icons.error_outline_rounded,
              title: 'Course Unavailable',
              message: text,
            ),
          ),
        ],
      ),
    );
  }
}
