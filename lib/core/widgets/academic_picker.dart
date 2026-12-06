import 'package:flutter/material.dart';
import 'package:study_mate/core/constants/app_constants.dart';
import 'package:study_mate/core/theme/app_colors.dart';
import 'package:study_mate/core/utils/file_helper.dart';
import 'package:study_mate/core/widgets/custom_dropdown.dart';

/// Academic data helpers for departments, semesters, and sections.
class Academic {
  static const List<String> departments = [
    'Computer Science',
    'Software Engineering',
    'Information Technology',
    'Electrical Engineering',
    'Mechanical Engineering',
    'Civil Engineering',
    'Business Administration',
    'Mathematics',
    'Physics',
  ];

  static const List<int> semesters = AppConstants.defaultSemesters;

  static const List<String> sections = AppConstants.defaultSections;

  /// "Computer Science • Sem 3 • Sec A"
  static String label(Map<dynamic, dynamic> data) {
    final d = data['department']?.toString() ?? '';
    final s = data['semester']?.toString() ?? '';
    final c = data['section']?.toString() ?? '';
    return [
      if (d.isNotEmpty) d,
      if (s.isNotEmpty) 'Sem $s',
      if (c.isNotEmpty) 'Sec $c',
    ].join(' • ');
  }
}

/// Backward-compatible wrapper delegating to [FileHelper.formatSize].
String formatFileSize(int bytes) => FileHelper.formatSize(bytes);

/// True when the profile (student) belongs to the class's section.
bool matchesAcademic(Map<dynamic, dynamic> cls, Map<dynamic, dynamic> profile) {
  final dept = cls['department']?.toString() ?? '';
  if (dept.isEmpty) return true;

  return profile['department']?.toString() == dept &&
      profile['semester']?.toString() == cls['semester']?.toString() &&
      (profile['section']?.toString().toUpperCase() ?? '') ==
          (cls['section']?.toString().toUpperCase() ?? '');
}

bool hasAcademicProfile(Map<dynamic, dynamic> data) {
  bool filled(String k) => (data[k]?.toString() ?? '').isNotEmpty;
  return filled('department') && filled('semester') && filled('section');
}

/// Department + Semester + Section dropdowns.
/// Used in registration, profile editing, classes, marks, notes, and attendance.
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
