import 'package:flutter/material.dart';
import 'package:study_mate/core/constants/app_constants.dart';
import 'package:study_mate/core/theme/app_colors.dart';
import 'package:study_mate/core/utils/ui_helper.dart';
import 'package:study_mate/core/widgets/academic_picker.dart';
import 'package:study_mate/core/widgets/custom_dropdown.dart';
import 'package:study_mate/core/widgets/custom_text_field.dart';
import 'package:study_mate/data/dummy_data.dart';
import 'package:study_mate/models/user_model.dart';

/// Shows an Add or Edit User dialog for Administrators.
Future<void> showUserFormDialog(
  BuildContext context, {
  UserModel? existing,
  String defaultRole = AppConstants.roleStudent,
}) async {
  final isEditing = existing != null;

  // The previous implementation created local-only accounts with a shared
  // password. Keep this screen fail-closed until the server-side invitation
  // and administrator profile-management endpoints are connected.
  await showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Secure user management unavailable'),
      content: const Text(
        'Creating or editing accounts is temporarily disabled. '
        'StudyMate must use a verified server-side administrator workflow; '
        'no local or default-password account will be created.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext),
          child: const Text('OK'),
        ),
      ],
    ),
  );
  return;
  final nameCtrl = TextEditingController(text: existing?.name ?? '');
  final emailCtrl = TextEditingController(text: existing?.email ?? '');
  final subjectCtrl = TextEditingController(text: existing?.subject ?? '');
  var role = existing?.role.toLowerCase() ?? defaultRole;
  var department = existing?.department ??
      (Academic.departments.isNotEmpty ? Academic.departments.first : null);
  var semester = existing?.semester ?? 1;
  var section = existing?.section ?? 'A';
  final formKey = GlobalKey<FormState>();

  await showDialog<void>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (_, setDialogState) => AlertDialog(
        title: Text(
          isEditing ? 'Edit User' : 'Add User',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        content: SizedBox(
          width: 440,
          child: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AppDropdown<String>(
                    value: role,
                    label: 'Role',
                    prefixIcon: Icons.badge_outlined,
                    focusColor: AppColors.adminPrimary,
                    items: const [
                      DropdownMenuItem(
                        value: AppConstants.roleStudent,
                        child: Text('Student'),
                      ),
                      DropdownMenuItem(
                        value: AppConstants.roleTeacher,
                        child: Text('Teacher'),
                      ),
                      DropdownMenuItem(
                        value: AppConstants.roleAdmin,
                        child: Text('Administrator'),
                      ),
                    ],
                    onChanged: (v) {
                      if (v != null) setDialogState(() => role = v);
                    },
                  ),
                  const SizedBox(height: 12),
                  AppTextField(
                    controller: nameCtrl,
                    label: 'Full Name',
                    prefixIcon: Icons.person_outline_rounded,
                    focusColor: AppColors.adminPrimary,
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Please enter name'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  AppTextField(
                    controller: emailCtrl,
                    label: 'Email Address',
                    prefixIcon: Icons.mail_outline_rounded,
                    keyboardType: TextInputType.emailAddress,
                    focusColor: AppColors.adminPrimary,
                    validator: (v) {
                      final t = v?.trim() ?? '';
                      if (t.isEmpty) return 'Please enter email';
                      if (!t.contains('@')) return 'Enter a valid email';
                      return null;
                    },
                  ),
                  if (role == AppConstants.roleStudent) ...[
                    const SizedBox(height: 12),
                    AcademicPicker(
                      accent: AppColors.adminPrimary,
                      department: department,
                      semester: semester,
                      section: section,
                      onDepartment: (v) =>
                          setDialogState(() => department = v),
                      onSemester: (v) {
                        if (v != null) setDialogState(() => semester = v);
                      },
                      onSection: (v) {
                        if (v != null) setDialogState(() => section = v);
                      },
                    ),
                  ] else if (role == AppConstants.roleTeacher) ...[
                    const SizedBox(height: 12),
                    AppDropdown<String>(
                      value: Academic.departments.contains(department)
                          ? department
                          : null,
                      label: 'Department',
                      prefixIcon: Icons.account_balance_rounded,
                      focusColor: AppColors.adminPrimary,
                      items: Academic.departments
                          .map(
                            (d) => DropdownMenuItem(
                              value: d,
                              child: Text(d, overflow: TextOverflow.ellipsis),
                            ),
                          )
                          .toList(),
                      onChanged: (v) => setDialogState(() => department = v),
                    ),
                    const SizedBox(height: 12),
                    AppTextField(
                      controller: subjectCtrl,
                      label: 'Specialization (optional)',
                      prefixIcon: Icons.menu_book_outlined,
                      focusColor: AppColors.adminPrimary,
                    ),
                  ],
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
              final user = UserModel(
                id: existing?.id ??
                    'usr_${DateTime.now().microsecondsSinceEpoch}',
                name: nameCtrl.text.trim(),
                email: emailCtrl.text.trim().toLowerCase(),
                role: role,
                department: role == AppConstants.roleAdmin
                    ? 'Administration'
                    : department,
                semester: role == AppConstants.roleStudent ? semester : null,
                section: role == AppConstants.roleStudent ? section : null,
                subject: role == AppConstants.roleTeacher &&
                        subjectCtrl.text.trim().isNotEmpty
                    ? subjectCtrl.text.trim()
                    : null,
              );

              try {
                if (isEditing) {
                  AppDataStore.instance.updateUser(user);
                } else {
                  AppDataStore.instance.addUser(user);
                }
                Navigator.pop(ctx);
                UiHelper.showSnackBar(
                  context,
                  isEditing ? 'User updated.' : 'User added.',
                  isSuccess: true,
                );
              } catch (e) {
                UiHelper.showSnackBar(context, '$e', isSuccess: false);
              }
            },
            child: Text(isEditing ? 'Save Changes' : 'Add User'),
          ),
        ],
      ),
    ),
  );
}

