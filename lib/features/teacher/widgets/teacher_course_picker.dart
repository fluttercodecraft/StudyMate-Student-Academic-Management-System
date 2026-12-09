import 'package:flutter/material.dart';
import 'package:study_mate/core/theme/app_colors.dart';
import 'package:study_mate/core/widgets/custom_dropdown.dart';
import 'package:study_mate/core/widgets/empty_state.dart';
import 'package:study_mate/core/services/supabase_service.dart';

/// Shared loader for teacher-owned courses used across Teacher screens.
Future<List<Map<String, String>>> loadTeacherCourses() async {
  final userId = SupabaseService.currentUserId;
  if (userId == null) return [];

  final rows = await SupabaseService.client
      .from('courses')
      .select()
      .or('teacher_id.eq.$userId,teacherId.eq.$userId')
      .order('created_at', ascending: false);

  return rows.map((raw) {
    final row = Map<String, dynamic>.from(raw);
    return {
      'id': (row['id'] ?? row['course_id'] ?? row['courseId'] ?? '').toString(),
      'name': (row['course_name'] ?? row['courseName'] ?? 'Unnamed Course')
          .toString(),
      'code': (row['course_code'] ?? row['courseCode'] ?? '').toString(),
      'teacher': (row['teacher_name'] ?? row['teacherName'] ?? 'Teacher')
          .toString(),
    };
  }).where((course) => course['id']!.isNotEmpty).toList();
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

