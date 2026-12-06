import 'package:flutter/material.dart';
import 'package:study_mate/core/theme/app_colors.dart';
import 'package:study_mate/core/utils/ui_helper.dart';
import 'package:study_mate/core/widgets/custom_dropdown.dart';
import 'package:study_mate/core/widgets/custom_text_field.dart';
import 'package:study_mate/data/department_data.dart';
import 'package:study_mate/models/department.dart';
import 'package:study_mate/models/semester.dart';
import 'package:study_mate/models/subject.dart';

/// Shows an Add or Edit Subject dialog scoped to [department] and [semester].
Future<void> showSubjectDialog(
  BuildContext context, {
  required Department department,
  required Semester semester,
  Subject? existing,
}) async {
  final isEditing = existing != null;
  final nameCtrl = TextEditingController(text: existing?.name ?? '');
  final codeCtrl = TextEditingController(text: existing?.code ?? '');
  final creditsCtrl = TextEditingController(text: existing?.creditHours ?? '');
  var selectedType = existing?.type ?? SubjectType.theory;
  final formKey = GlobalKey<FormState>();

  await showDialog<void>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (_, setDialogState) => AlertDialog(
        title: Text(
          isEditing ? 'Edit Subject' : 'Add Subject',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        content: SizedBox(
          width: 420,
          child: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${department.name}  •  ${semester.title}',
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w600,
                      fontSize: 12.5,
                    ),
                  ),
                  const SizedBox(height: 14),
                  AppTextField(
                    controller: nameCtrl,
                    label: 'Subject Name',
                    hint: 'e.g. Data Structures and Algorithms',
                    prefixIcon: Icons.menu_book_rounded,
                    focusColor: AppColors.adminPrimary,
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Please enter subject name'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  AppTextField(
                    controller: codeCtrl,
                    label: 'Course Code (optional)',
                    hint: 'e.g. CS-201',
                    prefixIcon: Icons.tag_rounded,
                    textCapitalization: TextCapitalization.characters,
                    focusColor: AppColors.adminPrimary,
                  ),
                  const SizedBox(height: 12),
                  AppTextField(
                    controller: creditsCtrl,
                    label: 'Credit Hours (optional)',
                    hint: 'e.g. 3+1 or 3',
                    prefixIcon: Icons.schedule_rounded,
                    focusColor: AppColors.adminPrimary,
                  ),
                  const SizedBox(height: 12),
                  AppDropdown<SubjectType>(
                    value: selectedType,
                    label: 'Subject Type',
                    prefixIcon: Icons.category_outlined,
                    focusColor: AppColors.adminPrimary,
                    items: SubjectType.values
                        .map(
                          (type) => DropdownMenuItem(
                            value: type,
                            child: Text(type.label),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setDialogState(() => selectedType = v);
                    },
                  ),
                ],
              ),
            ),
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
              if (!formKey.currentState!.validate()) return;
              final name = nameCtrl.text.trim();
              final code = codeCtrl.text.trim();
              final credits = creditsCtrl.text.trim();

              try {
                if (isEditing) {
                  DepartmentData.instance.updateSubject(
                    existing.id,
                    existing.copyWith(
                      name: name,
                      code: code.isEmpty ? null : code,
                      creditHours: credits.isEmpty ? null : credits,
                      type: selectedType,
                    ),
                  );
                } else {
                  DepartmentData.instance.addSubject(
                    department.id,
                    semester.id,
                    Subject(
                      id: 'sub_${DateTime.now().microsecondsSinceEpoch}',
                      name: name,
                      code: code.isEmpty ? null : code,
                      creditHours: credits.isEmpty ? null : credits,
                      type: selectedType,
                    ),
                  );
                }
                Navigator.pop(ctx);
                UiHelper.showSnackBar(
                  context,
                  isEditing ? 'Subject updated.' : 'Subject added.',
                  isSuccess: true,
                );
              } catch (e) {
                UiHelper.showSnackBar(context, '$e', isSuccess: false);
              }
            },
            child: Text(isEditing ? 'Save Changes' : 'Add Subject'),
          ),
        ],
      ),
    ),
  );
}

