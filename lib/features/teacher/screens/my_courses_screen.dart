import 'package:flutter/material.dart';
import 'package:study_mate/Services/course_service.dart';
import 'package:study_mate/core/theme/app_colors.dart';
import 'package:study_mate/core/utils/ui_helper.dart';
import 'package:study_mate/core/widgets/course_card.dart';
import 'package:study_mate/core/widgets/custom_app_bar.dart';
import 'package:study_mate/core/widgets/empty_state.dart';
import 'package:study_mate/core/widgets/loading_state.dart';
import 'package:study_mate/data/dummy_data.dart';
import 'package:study_mate/models/course.dart';
import 'package:study_mate/navigation/app_routes.dart';

class MyCoursesScreen extends StatefulWidget {
  const MyCoursesScreen({super.key});

  @override
  State<MyCoursesScreen> createState() => _MyCoursesScreenState();
}

class _MyCoursesScreenState extends State<MyCoursesScreen> {
  final CourseService _courseService = CourseService();
  late Future<List<CourseModel>> _coursesFuture;

  @override
  void initState() {
    super.initState();
    _coursesFuture = _loadCourses();
  }

  Future<List<CourseModel>> _loadCourses() {
    final uid = AppDataStore.instance.currentUser?.id;
    return _courseService.getCourses(teacherId: uid);
  }

  Future<void> _reload() async {
    setState(() => _coursesFuture = _loadCourses());
    await _coursesFuture;
  }

  Future<void> _confirmDelete(String courseId, String courseName) async {
    final ok = await UiHelper.confirmDialog(
      context,
      title: 'Delete Course',
      message: 'Are you sure you want to delete "$courseName"?',
      confirmLabel: 'Delete',
      isDestructive: true,
    );
    if (!ok || !mounted) return;

    try {
      await _courseService.deleteCourse(courseId);
      if (!mounted) return;
      UiHelper.showSnackBar(
        context,
        'Course deleted successfully.',
        isSuccess: true,
      );
      await _reload();
    } catch (error) {
      if (mounted) {
        UiHelper.showSnackBar(
          context,
          'Could not delete course: $error',
          isSuccess: false,
        );
      }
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
            child: FutureBuilder<List<CourseModel>>(
              future: _coursesFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const LoadingState();
                }
                if (snapshot.hasError) {
                  return EmptyState(
                    icon: Icons.cloud_off_rounded,
                    title: 'Could not load courses',
                    message: snapshot.error.toString(),
                    actionLabel: 'Retry',
                    onAction: _reload,
                  );
                }

                final courses = snapshot.data ?? const <CourseModel>[];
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
                  onRefresh: _reload,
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
                      final courseName = course.courseName.isEmpty
                          ? 'Unnamed Course'
                          : course.courseName;

                      return CourseCard(
                        title: courseName,
                        code: course.courseCode.isEmpty
                            ? 'No Code'
                            : course.courseCode,
                        description: course.description.isEmpty
                            ? 'No description available'
                            : course.description,
                        instructor: course.teacherName.isEmpty
                            ? 'Teacher'
                            : course.teacherName,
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
                              _confirmDelete(course.id, courseName),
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
        onPressed: () async {
          await Navigator.pushNamed(context, AppRoutes.createCourse);
          if (mounted) await _reload();
        },
        child: const Icon(Icons.add_rounded),
      ),
    );
  }
}
