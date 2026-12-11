import 'package:flutter/material.dart';
import 'package:study_mate/core/constants/app_constants.dart';
import 'package:study_mate/core/theme/app_colors.dart';
import 'package:study_mate/core/utils/file_helper.dart';
import 'package:study_mate/core/utils/ui_helper.dart';
import 'package:study_mate/core/widgets/academic_picker.dart';
import 'package:study_mate/core/widgets/custom_app_bar.dart';
import 'package:study_mate/core/widgets/custom_button.dart';
import 'package:study_mate/core/widgets/custom_card.dart';
import 'package:study_mate/core/widgets/empty_state.dart';
import 'package:study_mate/data/dummy_data.dart';
import 'package:study_mate/features/admin/widgets/user_form_dialog.dart';
import 'package:study_mate/models/user_model.dart';

/// Admin directory for viewing, adding, editing, and removing users
/// (Students, Teachers, and Administrators).
class ManageUsersScreen extends StatefulWidget {
  final String initialRoleFilter;
  final String title;

  const ManageUsersScreen({
    super.key,
    this.initialRoleFilter = 'all',
    this.title = 'Manage Users',
  });

  @override
  State<ManageUsersScreen> createState() => _ManageUsersScreenState();
}

class _ManageUsersScreenState extends State<ManageUsersScreen> {
  final AppDataStore _store = AppDataStore.instance;
  late String _roleFilter;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _roleFilter = widget.initialRoleFilter;
  }

  Future<void> _confirmDelete(UserModel user) async {
    UiHelper.showSnackBar(
      context,
      'User deletion is disabled until a server-side administrator workflow is connected.',
      isSuccess: false,
    );
    return;
    final ok = await UiHelper.confirmDialog(
      context,
      title: 'Delete User?',
      message: 'Remove "${user.name}" (${user.email}) from StudyMate?',
      confirmLabel: 'Delete',
      isDestructive: true,
    );
    if (!ok || !mounted) return;
    try {
      _store.deleteUser(user.id);
      UiHelper.showSnackBar(context, '${user.name} removed.', isSuccess: true);
    } catch (e) {
      UiHelper.showSnackBar(context, '$e', isSuccess: false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _store,
      builder: (context, _) {
        final q = _query.trim().toLowerCase();
        final filtered = _store.users.where((u) {
          final matchesRole = switch (_roleFilter) {
            AppConstants.roleStudent => u.isStudent,
            AppConstants.roleTeacher => u.isTeacher,
            AppConstants.roleAdmin => u.isAdmin,
            _ => true,
          };
          if (!matchesRole) return false;
          if (q.isEmpty) return true;
          return u.name.toLowerCase().contains(q) ||
              u.email.toLowerCase().contains(q) ||
              (u.department ?? '').toLowerCase().contains(q);
        }).toList();

        final defaultNewRole = switch (_roleFilter) {
          AppConstants.roleTeacher => AppConstants.roleTeacher,
          AppConstants.roleAdmin => AppConstants.roleAdmin,
          _ => AppConstants.roleStudent,
        };

        return Scaffold(
          backgroundColor: AppColors.background,
          floatingActionButton: FloatingActionButton.extended(
            backgroundColor: AppColors.adminPrimary,
            foregroundColor: AppColors.surface,
            onPressed: () => showUserFormDialog(
              context,
              defaultRole: defaultNewRole,
            ),
            icon: const Icon(Icons.person_add_rounded),
            label: const Text(
              'Add User',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          body: Column(
            children: [
              AppGradientHeader(
                title: widget.title,
                gradientColors: AppGradientHeader.adminGradient,
                icon: Icons.manage_accounts_rounded,
                bottom: TextField(
                  onChanged: (v) => setState(() => _query = v),
                  style: const TextStyle(fontSize: 14),
                  decoration: InputDecoration(
                    hintText: 'Search by name, email or department...',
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
                child: Column(
                  children: [
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.fromLTRB(18, 16, 18, 6),
                      child: Row(
                        children: [
                          AppFilterChip(
                            label: 'All (${_store.users.length})',
                            selected: _roleFilter == 'all',
                            selectedColor: AppColors.adminPrimary,
                            onTap: () => setState(() => _roleFilter = 'all'),
                          ),
                          const SizedBox(width: 8),
                          AppFilterChip(
                            label: 'Students (${_store.students.length})',
                            selected: _roleFilter == AppConstants.roleStudent,
                            selectedColor: AppColors.primary,
                            onTap: () => setState(
                              () => _roleFilter = AppConstants.roleStudent,
                            ),
                          ),
                          const SizedBox(width: 8),
                          AppFilterChip(
                            label: 'Teachers (${_store.teachers.length})',
                            selected: _roleFilter == AppConstants.roleTeacher,
                            selectedColor: AppColors.secondary,
                            onTap: () => setState(
                              () => _roleFilter = AppConstants.roleTeacher,
                            ),
                          ),
                          const SizedBox(width: 8),
                          AppFilterChip(
                            label:
                                'Admins (${_store.users.where((u) => u.isAdmin).length})',
                            selected: _roleFilter == AppConstants.roleAdmin,
                            selectedColor: AppColors.adminPrimary,
                            onTap: () => setState(
                              () => _roleFilter = AppConstants.roleAdmin,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: filtered.isEmpty
                          ? const EmptyState(
                              icon: Icons.group_off_rounded,
                              title: 'No matching users',
                              message:
                                  'Try another filter or add a new user account.',
                              accentColor: AppColors.adminPrimary,
                            )
                          : ListView.builder(
                              padding:
                                  const EdgeInsets.fromLTRB(18, 10, 18, 90),
                              itemCount: filtered.length,
                              itemBuilder: (_, index) =>
                                  _userTile(filtered[index]),
                            ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _userTile(UserModel user) {
    final (Color roleColor, Color roleBg, String roleLabel) = user.isAdmin
        ? (AppColors.adminPrimary, AppColors.adminLight, 'ADMIN')
        : user.isTeacher
            ? (AppColors.secondary, AppColors.purpleLight, 'TEACHER')
            : (AppColors.primary, AppColors.primaryLight, 'STUDENT');

    final details = user.isStudent
        ? Academic.label(user)
        : [
            if ((user.department ?? '').isNotEmpty) user.department!,
            if ((user.subject ?? '').isNotEmpty) user.subject!,
          ].join(' • ');

    return AppCard(
      padding: const EdgeInsets.all(14),
      hasShadow: false,
      borderColor: AppColors.border,
      child: Row(
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: roleBg,
            child: Text(
              FileHelper.firstInitial(user.name),
              style: TextStyle(color: roleColor, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        user.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14.5,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: roleBg,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        roleLabel,
                        style: TextStyle(
                          color: roleColor,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  user.email,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
                if (details.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    details,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 11.5,
                    ),
                  ),
                ],
              ],
            ),
          ),
          IconButton(
            tooltip: 'Edit user',
            icon: const Icon(Icons.edit_outlined, size: 19),
            color: AppColors.textSecondary,
            onPressed: () => showUserFormDialog(context, existing: user),
          ),
          IconButton(
            tooltip: 'Delete user',
            icon: const Icon(Icons.delete_outline_rounded, size: 19),
            color: AppColors.error,
            onPressed: () => _confirmDelete(user),
          ),
        ],
      ),
    );
  }
}

