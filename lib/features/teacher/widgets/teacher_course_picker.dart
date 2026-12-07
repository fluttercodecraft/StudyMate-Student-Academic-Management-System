import 'package:flutter/material.dart';
import 'package:study_mate/core/theme/app_colors.dart';
import 'package:study_mate/core/widgets/custom_dropdown.dart';
import 'package:study_mate/core/widgets/empty_state.dart';
import 'package:study_mate/data/dummy_data.dart';

/// Shared loader for teacher-owned courses used across Teacher screens.
Future<List<Map<String, String>>> loadTeacherCourses() async {
  final store = AppDataStore.instance;
  final uid = store.currentUser?.id;
  final courses = uid == null ? store.courses : store.coursesForTeacher(uid);

  return courses
      .map(
        (course) => {
          'id': course.id,
          'name': course.courseName.isEmpty
              ? 'Unnamed Course'
              : course.courseName,
          'code': course.courseCode,
          'teacher': course.teacherName,
        },
      )
      .toList();
}

/// Reusable course selector dropdown with loading and empty states.
class TeacherCourseField extends StatelessWidget {
  final bool loading;
  final List<Map<String, String>> courses;
  final String? selectedCourseId;
  final ValueChanged<String?>? onChanged;
  final String emptyMessage;
  final String? label;

  const TeacherCourseField({
    super.key,
    required this.loading,
    required this.courses,
    required this.selectedCourseId,
    required this.onChanged,
    this.emptyMessage = 'You have no courses yet. Create a course first.',
    this.label,
  });

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const SizedBox(
        height: 48,
        child: LoadingState(color: AppColors.secondary),
      );
    }

    if (courses.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.warningLight,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Text(
          emptyMessage,
          style: const TextStyle(color: AppColors.warningText, fontSize: 13),
        ),
      );
    }

    return AppDropdown<String>(
      value: courses.any((c) => c['id'] == selectedCourseId)
          ? selectedCourseId
          : null,
      label: label,
      hint: label == null ? 'Select a course' : null,
      prefixIcon: label != null ? Icons.menu_book_rounded : null,
      focusColor: AppColors.secondary,
      isDense: true,
      items: courses.map((course) {
        final code = course['code'] ?? '';
        final name = course['name'] ?? 'Unnamed Course';
        return DropdownMenuItem<String>(
          value: course['id'],
          child: Text(
            code.isEmpty ? name : '$name ($code)',
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 14),
          ),
        );
      }).toList(),
      onChanged: onChanged,
    );
  }
}

