import 'package:flutter/material.dart';
import 'package:study_mate/core/theme/app_colors.dart';
import 'package:study_mate/core/utils/ui_helper.dart';
import 'package:study_mate/core/widgets/custom_text_field.dart';
import 'package:study_mate/data/department_data.dart';
import 'package:study_mate/models/department.dart';

/// Shows an Add or Edit Department dialog for administrators.
Future<void> showDepartmentDialog(
  BuildContext context, {
  Department? existing,
}) async {
  final isEditing = existing != null;
  final nameCtrl = TextEditingController(text: existing?.name ?? '');
  final descCtrl = TextEditingController(text: existing?.description ?? '');
  final formKey = GlobalKey<FormState>();

  await showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(
        isEditing ? 'Edit Department' : 'Add Department',
        style: const TextStyle(fontWeight: FontWeight.bold),
      ),
      content: SizedBox(
        width: 400,
        child: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppTextField(
                controller: nameCtrl,
                label: 'Department Name',
                hint: 'e.g. Computer Software Engineering',
                prefixIcon: Icons.account_balance_rounded,
                focusColor: AppColors.adminPrimary,
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Please enter department name'
                    : null,
              ),
              const SizedBox(height: 14),
              AppTextField(
                controller: descCtrl,
                label: 'Description (optional)',
                hint: 'Short description or notes',
                maxLines: 3,
                focusColor: AppColors.adminPrimary,
              ),
            ],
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
            final desc = descCtrl.text.trim();

            try {
              if (isEditing) {
                DepartmentData.instance.updateDepartment(
                  existing.id,
                  existing.copyWith(
                    name: name,
                    description: desc.isEmpty ? null : desc,
                  ),
                );
              } else {
                DepartmentData.instance.addDepartment(
                  Department(
                    id: 'dept_${DateTime.now().microsecondsSinceEpoch}',
                    name: name,
                    description: desc.isEmpty ? null : desc,
                    isCurriculumAvailable: true,
                  ),
                );
              }
              Navigator.pop(ctx);
              UiHelper.showSnackBar(
                context,
                isEditing ? 'Department updated.' : 'Department added.',
                isSuccess: true,
              );
            } catch (e) {
              UiHelper.showSnackBar(context, '$e', isSuccess: false);
            }
          },
          child: Text(isEditing ? 'Save Changes' : 'Add Department'),
        ),
      ],
    ),
  );
}

