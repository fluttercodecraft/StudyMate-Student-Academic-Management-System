import 'package:flutter/material.dart';
import 'package:study_mate/core/services/supabase_database.dart';
import 'package:study_mate/core/theme/app_colors.dart';
import 'package:study_mate/core/utils/ui_helper.dart';
import 'package:study_mate/core/widgets/course_card.dart';
import 'package:study_mate/core/widgets/custom_app_bar.dart';
import 'package:study_mate/core/widgets/empty_state.dart';
import 'package:study_mate/navigation/app_routes.dart';
import 'package:study_mate/services/course_service.dart';

class MyCoursesScreen extends StatefulWidget {
  const MyCoursesScreen({super.key});

  @override
  State<MyCoursesScreen> createState() => _MyCoursesScreenState();
}

class _MyCoursesScreenState extends State<MyCoursesScreen> {
  final CourseService _courseService = CourseService();

  Future<void> _confirmDelete(String courseId, String courseName) async {
    final ok = await UiHelper.confirmDialog(
      context,
      title: 'Delete Course',
      message: 'Are you sure you want to delete "$courseName"?',
      confirmLabel: 'Delete',
      isDestructive: true,
    );
    if (!ok) return;

    try {
      await _courseService.deleteCourse(courseId);
      if (!mounted) return;
      UiHelper.showSnackBar(
        context,
        'Course deleted successfully.',
        isSuccess: true,
      );
    } catch (e) {
      if (!mounted) return;
      UiHelper.showSnackBar(
        context,
        'Failed to delete course: $e',
        isSuccess: false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      body: Column(
        children: [
          const AppGradientHeader(
            title: 'My Courses',
            gradientColors: AppGradientHeader.teacherGradient,
            icon: Icons.menu_book_rounded,
          ),
          Expanded(
            child: StreamBuilder<DatabaseEvent>(
              stream: _courseService.getCourses(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const LoadingState();
                }

                if (snapshot.hasError) {
                  return EmptyState(
                    icon: Icons.error_outline_rounded,
                    title: 'Something went wrong',
                    message: '${snapshot.error}',
                  );
                }

                final data = snapshot.data?.snapshot.value;
                final courses = <Map<String, dynamic>>[];

                if (data is Map) {
                  data.forEach((key, value) {
                    if (value is Map) {
                      final course = Map<String, dynamic>.from(value);
                      course['courseId'] = course['courseId'] ?? key;
                      courses.add(course);
                    }
                  });
                }

                if (courses.isEmpty) {
                  return EmptyState(
                    icon: Icons.menu_book_rounded,
                    title: 'No Courses Yet',
                    message:
                        'You have not created any courses yet.\nCreate your first course to get started.',
                    actionLabel: 'Create Course',
                    onAction: () =>
                        Navigator.pushNamed(context, AppRoutes.createCourse),
                  );
                }

                return RefreshIndicator(
                  color: AppColors.primary,
                  onRefresh: () async => setState(() {}),
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
                    itemCount: courses.length + 1,
                    itemBuilder: (context, index) {
                      if (index == 0) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Text(
                            '${courses.length} course${courses.length == 1 ? '' : 's'} available',
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        );
                      }

                      final course = courses[index - 1];
                      final courseId = course['courseId']?.toString() ?? '';
                      final courseName = course['courseName']?.toString() ??
                          'Unnamed Course';

                      return CourseCard(
                        title: courseName,
                        code: course['courseCode']?.toString() ?? 'No Code',
                        description: course['description']?.toString() ??
                            'No description available',
                        instructor:
                            course['teacherName']?.toString() ?? 'Teacher',
                        index: index - 1,
                        badge: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.successSoft,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Text(
                            'Active',
                            style: TextStyle(
                              color: AppColors.successDark,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        trailing: IconButton(
                          icon: const Icon(
                            Icons.delete_outline_rounded,
                            color: AppColors.error,
                          ),
                          onPressed: () =>
                              _confirmDelete(courseId, courseName),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.surface,
        onPressed: () => Navigator.pushNamed(context, AppRoutes.createCourse),
        child: const Icon(Icons.add_rounded),
      ),
    );
  }
}
