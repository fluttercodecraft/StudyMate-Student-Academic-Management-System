import 'package:flutter/material.dart';
import 'package:study_mate/Services/course_service.dart';
import 'package:study_mate/core/theme/app_colors.dart';
import 'package:study_mate/core/widgets/course_card.dart';
import 'package:study_mate/core/widgets/custom_app_bar.dart';
import 'package:study_mate/core/widgets/empty_state.dart';
import 'package:study_mate/data/dummy_data.dart';
import 'package:study_mate/features/student/screens/course_details_screen.dart';
import 'package:study_mate/models/course.dart';

class CoursesScreen extends StatefulWidget {
  const CoursesScreen({super.key});

  @override
  State<CoursesScreen> createState() => _CoursesScreenState();
}

class _CoursesScreenState extends State<CoursesScreen> {
  final CourseService _courseService = CourseService();
  String _query = '';
  late Future<List<CourseModel>> _future;

  @override
  void initState() {
    super.initState();
    _future = _courseService.getCourses();
  }

  Future<void> _reload() async {
    setState(() => _future = _courseService.getCourses());
    await _future;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          AppGradientHeader(
            title: 'Courses',
            icon: Icons.menu_book_rounded,
            bottom: TextField(
              onChanged: (value) => setState(() => _query = value),
              style: const TextStyle(fontSize: 14),
              decoration: InputDecoration(
                hintText: 'Search courses, codes, teachers...',
                hintStyle: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 13,
                ),
                prefixIcon: const Icon(
                  Icons.search_rounded,
                  color: AppColors.textSecondary,
                ),
                filled: true,
                fillColor: AppColors.surface,
                contentPadding: const EdgeInsets.symmetric(vertical: 0),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(15),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          Expanded(
            child: FutureBuilder<List<CourseModel>>(
              future: _future,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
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
                  return const EmptyState(
                    icon: Icons.menu_book_rounded,
                    title: 'No Courses Available',
                    message: 'Courses created by your teachers will appear here.',
                  );
                }

                final query = _query.trim().toLowerCase();
                final filtered = query.isEmpty
                    ? courses
                    : courses.where((course) {
                        return course.courseName.toLowerCase().contains(query) ||
                            course.courseCode.toLowerCase().contains(query) ||
                            course.teacherName.toLowerCase().contains(query);
                      }).toList();

                return RefreshIndicator(
                  color: AppColors.primary,
                  onRefresh: _reload,
                  child: filtered.isEmpty
                      ? ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          children: const [
                            SizedBox(height: 60),
                            EmptyState(
                              icon: Icons.search_off_rounded,
                              title: 'No matches',
                              message: 'Try a different name, code, or teacher.',
                            ),
                          ],
                        )
                      : ListView.builder(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(18, 18, 18, 30),
                          itemCount: filtered.length + 1,
                          itemBuilder: (context, index) {
                            if (index == 0) {
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: Text(
                                  '${filtered.length} course${filtered.length == 1 ? '' : 's'} available',
                                  style: const TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              );
                            }

                            final course = filtered[index - 1];
                            return CourseCard(
                              title: course.courseName.isEmpty
                                  ? 'Unnamed Course'
                                  : course.courseName,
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
                              onTap: () async {
                                await Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => CourseDetailsScreen(
                                      courseId: course.id,
                                    ),
                                  ),
                                );
                                if (mounted) await _reload();
                              },
                            );
                          },
                        ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
