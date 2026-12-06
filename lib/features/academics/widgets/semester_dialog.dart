import 'package:flutter/material.dart';
import 'package:study_mate/core/constants/app_constants.dart';
import 'package:study_mate/core/theme/app_colors.dart';
import 'package:study_mate/core/utils/ui_helper.dart';
import 'package:study_mate/core/widgets/custom_dropdown.dart';
import 'package:study_mate/data/department_data.dart';
import 'package:study_mate/models/department.dart';
import 'package:study_mate/models/semester.dart';

/// Shows an Add or Edit Semester dialog scoped to [department].
Future<void> showSemesterDialog(
  BuildContext context, {
  required Department department,
  String? initialSpecialization,
  Semester? existing,
}) async {
  final isEditing = existing != null;
  var semesterNumber = existing?.number ?? 1;
  var specialization = existing?.specialization ?? initialSpecialization;

  await showDialog<void>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (dialogCtx, setDialogState) => AlertDialog(
        title: Text(
          isEditing ? 'Edit Semester' : 'Add Semester',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        content: SizedBox(
          width: 380,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Department: ${department.name}',
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 16),
              if (department.specializations.isNotEmpty) ...[
                AppDropdown<String>(
                  value: department.specializations.contains(specialization)
                      ? specialization
                      : department.specializations.first,
                  label: 'Option / Specialization',
                  prefixIcon: Icons.category_rounded,
                  focusColor: AppColors.adminPrimary,
                  items: department.specializations
                      .map(
                        (s) => DropdownMenuItem(
                          value: s,
                          child: Text(s, overflow: TextOverflow.ellipsis),
                        ),
                      )
                      .toList(),
                  onChanged: (v) => setDialogState(() => specialization = v),
                ),
                const SizedBox(height: 14),
              ],
              AppDropdown<int>(
                value: semesterNumber,
                label: 'Semester Number',
                prefixIcon: Icons.timeline_rounded,
                focusColor: AppColors.adminPrimary,
                items: AppConstants.defaultSemesters
                    .map(
                      (n) => DropdownMenuItem(
                        value: n,
                        child: Text('Semester $n'),
                      ),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) setDialogState(() => semesterNumber = v);
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.adminPrimary,
              foregroundColor: AppColors.surface,
            ),
            onPressed: () {
              final resolvedSpec = department.specializations.isNotEmpty
                  ? (specialization ?? department.specializations.first)
                  : null;
              try {
                if (isEditing) {
                  DepartmentData.instance.updateSemester(
                    existing.id,
                    existing.copyWith(
                      number: semesterNumber,
                      specialization: resolvedSpec,
                    ),
                  );
                } else {
                  DepartmentData.instance.addSemester(
                    department.id,
                    Semester(
                      id: 'sem_${department.id}_$semesterNumber${DateTime.now().microsecondsSinceEpoch}',
                      number: semesterNumber,
                      specialization: resolvedSpec,
                    ),
                  );
                }
                Navigator.pop(ctx);
                UiHelper.showSnackBar(
                  context,
                  isEditing ? 'Semester updated.' : 'Semester added.',
                  isSuccess: true,
                );
              } catch (e) {
                UiHelper.showSnackBar(context, '$e', isSuccess: false);
              }
            },
            child: Text(isEditing ? 'Save Changes' : 'Add Semester'),
          ),
        ],
      ),
    ),
  );
}

