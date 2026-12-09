import 'package:flutter/material.dart';
import 'package:study_mate/Services/course_service.dart';
import 'package:study_mate/core/services/supabase_service.dart';
import 'package:study_mate/core/theme/app_colors.dart';
import 'package:study_mate/core/utils/file_helper.dart';
import 'package:study_mate/core/utils/ui_helper.dart';
import 'package:study_mate/core/widgets/custom_card.dart';
import 'package:study_mate/core/widgets/empty_state.dart';
import 'package:study_mate/models/course.dart';
import 'package:study_mate/features/student/screens/assignments_screen.dart';
import 'package:study_mate/features/student/screens/notes_screen.dart';
import 'package:study_mate/features/student/screens/quizzes_screen.dart';

class _CourseDetailsData {
  final CourseModel course;
  final bool isEnrolled;

  const _CourseDetailsData(this.course, this.isEnrolled);
}

class CourseDetailsScreen extends StatefulWidget {
  final String courseId;

  const CourseDetailsScreen({super.key, required this.courseId});

  @override
  State<CourseDetailsScreen> createState() => _CourseDetailsScreenState();
}

class _CourseDetailsScreenState extends State<CourseDetailsScreen> {
  final CourseService _courseService = CourseService();
  late Future<_CourseDetailsData> _future;

  @override
  void initState() {
    super.initState();
    _future = _loadDetails();
  }

  Future<_CourseDetailsData> _loadDetails() async {
    final course = await _courseService.getCourseById(widget.courseId);
    if (course == null) {
      throw StateError('This course no longer exists.');
    }
    final userId = SupabaseService.currentUserId;
    final enrolled = userId != null &&
        await _courseService.isEnrolled(
          courseId: widget.courseId,
          studentId: userId,
        );
    return _CourseDetailsData(course, enrolled);
  }

  Future<void> _toggleEnrollment(
    String courseName,
    bool wasEnrolled,
  ) async {
    final userId = SupabaseService.currentUserId;
    if (userId == null) {
      UiHelper.showSnackBar(context, 'Please log in again.');
      return;
    }

    try {
      if (wasEnrolled) {
        await _courseService.unenrollStudent(
          courseId: widget.courseId,
          studentId: userId,
        );
      } else {
        await _courseService.enrollStudent(
          courseId: widget.courseId,
          studentId: userId,
        );
      }
      if (!mounted) return;
      setState(() => _future = _loadDetails());
      UiHelper.showSnackBar(
        context,
        wasEnrolled
            ? 'Unenrolled from $courseName.'
            : 'Enrolled in $courseName successfully!',
        isSuccess: !wasEnrolled,
      );
    } catch (error) {
      if (mounted) {
        UiHelper.showSnackBar(
          context,
          'Could not update enrollment: $error',
          isSuccess: false,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: FutureBuilder<_CourseDetailsData>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError || snapshot.data == null) {
            return _errorBody(
              context,
              snapshot.error?.toString() ?? 'This course is unavailable.',
            );
          }

          final course = snapshot.data!.course;
          final isEnrolled = snapshot.data!.isEnrolled;
          final name = course.courseName.isEmpty
              ? 'Unnamed Course'
              : course.courseName;
          final code = course.courseCode.isEmpty
              ? 'No Code'
              : course.courseCode;
          final description = course.description.isEmpty
              ? 'No description available.'
              : course.description;
          final teacher = course.teacherName.isEmpty
              ? 'Teacher'
              : course.teacherName;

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
                              icon: isEnrolled
                                  ? Icons.verified_rounded
                                  : Icons.school_rounded,
                              color: isEnrolled
                                  ? AppColors.success
                                  : AppColors.primary,
                              backgroundColor: isEnrolled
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
                                    isEnrolled
                                        ? 'Currently Enrolled'
                                        : 'Not Enrolled',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                      color: isEnrolled
                                          ? AppColors.success
                                          : AppColors.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    isEnrolled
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
                              onPressed: () =>
                                  _toggleEnrollment(name, isEnrolled),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: isEnrolled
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
                              child: Text(
                                isEnrolled ? 'Unenroll' : 'Enroll',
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
