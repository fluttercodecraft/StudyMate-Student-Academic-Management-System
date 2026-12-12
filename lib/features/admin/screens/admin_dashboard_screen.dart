import 'package:flutter/material.dart';
import 'package:study_mate/Services/auth_service.dart';
import 'package:study_mate/core/constants/app_constants.dart';
import 'package:study_mate/core/theme/app_colors.dart';
import 'package:study_mate/core/utils/date_formatter.dart';
import 'package:study_mate/core/utils/file_helper.dart';
import 'package:study_mate/core/widgets/custom_card.dart';
import 'package:study_mate/data/department_data.dart';
import 'package:study_mate/data/dummy_data.dart';
import 'package:study_mate/features/academics/screens/academic_management_screen.dart';
import 'package:study_mate/features/admin/screens/admin_reports_screen.dart';
import 'package:study_mate/features/admin/screens/manage_courses_screen.dart';
import 'package:study_mate/features/admin/screens/manage_users_screen.dart';
import 'package:study_mate/features/auth/screens/login_screen.dart';
import 'package:study_mate/navigation/app_routes.dart';

class AdminDashboardScreen extends StatelessWidget {
  const AdminDashboardScreen({super.key});

  void _open(BuildContext context, Widget screen) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
  }

  Future<void> _logout(BuildContext context) async {
    try {
      await AuthService().signOut();
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Logout failed. Please try again.')),
      );
      return;
    }

    AppDataStore.instance.logout();
    if (!context.mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = AppDataStore.instance;
    final academic = DepartmentData.instance;

    return AnimatedBuilder(
      animation: Listenable.merge([store, academic]),
      builder: (_, _) {
        final admin = store.currentUser;
        final adminName = admin?.name ?? 'Administrator';
        final deptCount = academic.getDepartments().length;

        return Scaffold(
          backgroundColor: AppColors.background,
          body: SingleChildScrollView(
            child: Column(
              children: [
                _header(context, adminName, store, deptCount),
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 22, 18, 32),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SectionHeader(
                        title: 'Administration',
                        accentColor: AppColors.adminPrimary,
                      ),
                      _adminTiles(context),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _header(
    BuildContext context,
    String name,
    AppDataStore store,
    int deptCount,
  ) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        20,
        MediaQuery.of(context).padding.top + 16,
        20,
        24,
      ),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.adminPrimary, AppColors.adminDark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(30)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              GestureDetector(
                onTap: () =>
                    Navigator.pushNamed(context, AppRoutes.adminProfile),
                child: CircleAvatar(
                  radius: 24,
                  backgroundColor: AppColors.surface,
                  child: Text(
                    FileHelper.firstInitial(name, fallback: 'A'),
                    style: const TextStyle(
                      color: AppColors.adminPrimary,
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      DateFormatter.greeting(),
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.surface,
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              Material(
                color: Colors.white24,
                shape: const CircleBorder(),
                child: IconButton(
                  tooltip: 'Log out',
                  onPressed: () => _logout(context),
                  icon: const Icon(Icons.logout, color: AppColors.surface),
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          const Text(
            'Admin Control Center',
            style: TextStyle(
              color: AppColors.surface,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Manage departments, semesters, subjects, users & reports.',
            style: TextStyle(color: Colors.white70, fontSize: 13),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: StatTile(
                  icon: Icons.school_rounded,
                  value: '${store.students.length}',
                  label: 'Students',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: StatTile(
                  icon: Icons.co_present_rounded,
                  value: '${store.teachers.length}',
                  label: 'Teachers',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: StatTile(
                  icon: Icons.account_balance_rounded,
                  value: '$deptCount',
                  label: 'Departments',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: StatTile(
                  icon: Icons.menu_book_rounded,
                  value: '${store.courses.length}',
                  label: 'Courses',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _adminTiles(BuildContext context) {
    final tiles = [
      (
        icon: Icons.account_balance_rounded,
        title: 'Academic Management',
        subtitle: 'Manage Departments, Semesters & Subjects',
        color: AppColors.adminPrimary,
        onTap: () => _open(
          context,
          const AcademicManagementScreen(canManageOverride: true),
        ),
      ),
      (
        icon: Icons.school_rounded,
        title: 'Manage Students',
        subtitle: 'View, add, edit, and remove student records',
        color: AppColors.primary,
        onTap: () => _open(
          context,
          const ManageUsersScreen(
            initialRoleFilter: AppConstants.roleStudent,
            title: 'Manage Students',
          ),
        ),
      ),
      (
        icon: Icons.co_present_rounded,
        title: 'Manage Teachers',
        subtitle: 'Manage faculty profiles and departments',
        color: AppColors.secondary,
        onTap: () => _open(
          context,
          const ManageUsersScreen(
            initialRoleFilter: AppConstants.roleTeacher,
            title: 'Manage Teachers',
          ),
        ),
      ),
      (
        icon: Icons.menu_book_rounded,
        title: 'Manage Courses',
        subtitle: 'Create, update, and assign courses',
        color: AppColors.teal,
        onTap: () => _open(context, const ManageCoursesScreen()),
      ),
      (
        icon: Icons.manage_accounts_rounded,
        title: 'Manage All Users',
        subtitle: 'Full directory of students, teachers, and admins',
        color: AppColors.purple,
        onTap: () => _open(
          context,
          const ManageUsersScreen(
            initialRoleFilter: 'all',
            title: 'All Users',
          ),
        ),
      ),
      (
        icon: Icons.analytics_rounded,
        title: 'View Reports',
        subtitle: 'Enrollment, attendance, quiz & curriculum summary',
        color: AppColors.warningDark,
        onTap: () => _open(context, const AdminReportsScreen()),
      ),
      (
        icon: Icons.person_rounded,
        title: 'Manage Profile',
        subtitle: 'View account settings or sign out',
        color: AppColors.textSlate,
        onTap: () => Navigator.pushNamed(context, AppRoutes.adminProfile),
      ),
    ];

    return Column(
      children: tiles.map((tile) {
        return AppCard(
          onTap: tile.onTap,
          borderRadius: 18,
          borderColor: tile.color.withValues(alpha: 0.16),
          child: Row(
            children: [
              IconBadge(icon: tile.icon, color: tile.color),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tile.title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      tile.subtitle,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.arrow_forward_ios_rounded,
                size: 15,
                color: AppColors.textSecondary,
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}

