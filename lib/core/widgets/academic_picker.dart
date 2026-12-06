import 'package:flutter/material.dart';
import 'package:study_mate/core/constants/app_constants.dart';
import 'package:study_mate/core/theme/app_colors.dart';
import 'package:study_mate/core/utils/file_helper.dart';
import 'package:study_mate/core/widgets/custom_dropdown.dart';
import 'package:study_mate/data/department_data.dart';
import 'package:study_mate/models/user_model.dart';

/// Academic helpers reading the active department list from [DepartmentData].
class Academic {
  static List<String> get departments =>
      DepartmentData.instance.getDepartmentNames();

  static const List<int> semesters = AppConstants.defaultSemesters;

  static const List<String> sections = AppConstants.defaultSections;

  /// "Computer Software Engineering • Sem 3 • Sec A"
  static String labelFromValues({
    String? department,
    Object? semester,
    String? section,
  }) {
    final d = department?.trim() ?? '';
    final s = semester?.toString().trim() ?? '';
    final c = section?.trim() ?? '';
    return [
      if (d.isNotEmpty) d,
      if (s.isNotEmpty) 'Sem $s',
      if (c.isNotEmpty) 'Sec $c',
    ].join(' • ');
  }

  /// Backward-compatible label helper accepting either a [UserModel] or map.
  static String label(dynamic data) {
    if (data is UserModel) {
      return labelFromValues(
        department: data.department,
        semester: data.semester,
        section: data.section,
      );
    }
    if (data is Map) {
      return labelFromValues(
        department: data['department']?.toString(),
        semester: data['semester'],
        section: data['section']?.toString(),
      );
    }
    return '';
  }
}

/// Backward-compatible alias delegating to [FileHelper.formatSize].
String formatFileSize(int bytes) => FileHelper.formatSize(bytes);

/// True when the student belongs to the item's academic section.
bool matchesAcademicFields({
  required String department,
  required int semester,
  required String section,
  required UserModel? student,
}) {
  if (department.isEmpty) return true;
  if (student == null) return true;

  return (student.department ?? '') == department &&
      student.semester == semester &&
      (student.section ?? '').toUpperCase() == section.toUpperCase();
}

bool hasAcademicUser(UserModel user) {
  return (user.department ?? '').isNotEmpty &&
      user.semester != null &&
      (user.section ?? '').isNotEmpty;
}

/// Department + Semester + Section dropdowns.
class AcademicPicker extends StatelessWidget {
  final String? department;
  final int? semester;
  final String? section;
  final ValueChanged<String?> onDepartment;
  final ValueChanged<int?> onSemester;
  final ValueChanged<String?> onSection;
  final Color accent;
  final List<String>? departmentsList;

  const AcademicPicker({
    super.key,
    required this.department,
    required this.semester,
    required this.section,
    required this.onDepartment,
    required this.onSemester,
    required this.onSection,
    this.accent = AppColors.primary,
    this.departmentsList,
  });

  @override
  Widget build(BuildContext context) {
    final depts = departmentsList ?? Academic.departments;

    return Column(
      children: [
        AppDropdown<String>(
          value: depts.contains(department) ? department : null,
          label: 'Department',
          prefixIcon: Icons.account_balance_rounded,
          focusColor: accent,
          isDense: true,
          items: depts
              .map(
                (d) => DropdownMenuItem(
                  value: d,
                  child: Text(
                    d,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 14),
                  ),
                ),
              )
              .toList(),
          onChanged: onDepartment,
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: AppDropdown<int>(
                value: Academic.semesters.contains(semester) ? semester : null,
                label: 'Semester',
                prefixIcon: Icons.timeline_rounded,
                focusColor: accent,
                isDense: true,
                items: Academic.semesters
                    .map(
                      (s) => DropdownMenuItem(
                        value: s,
                        child: Text(
                          'Semester $s',
                          style: const TextStyle(fontSize: 14),
                        ),
                      ),
                    )
                    .toList(),
                onChanged: onSemester,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: AppDropdown<String>(
                value: Academic.sections.contains(section) ? section : null,
                label: 'Section',
                prefixIcon: Icons.group_work_rounded,
                focusColor: accent,
                isDense: true,
                items: Academic.sections
                    .map(
                      (s) => DropdownMenuItem(
                        value: s,
                        child: Text(
                          'Section $s',
                          style: const TextStyle(fontSize: 14),
                        ),
                      ),
                    )
                    .toList(),
                onChanged: onSection,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
