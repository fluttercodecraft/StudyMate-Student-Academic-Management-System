import 'package:flutter/material.dart';
import 'package:study_mate/core/theme/app_colors.dart';
import 'package:study_mate/core/widgets/custom_app_bar.dart';
import 'package:study_mate/core/widgets/custom_card.dart';
import 'package:study_mate/data/department_data.dart';
import 'package:study_mate/data/dummy_data.dart';

/// Academic & operational summary report screen for Administrators.
class AdminReportsScreen extends StatelessWidget {
  const AdminReportsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = AppDataStore.instance;
    final academic = DepartmentData.instance;

    return AnimatedBuilder(
      animation: Listenable.merge([store, academic]),
      builder: (_, _) {
        final departments = academic.getDepartments();
        final semesterCount =
            departments.fold<int>(0, (sum, d) => sum + d.semesters.length);
        final subjectCount = departments.fold<int>(
          0,
          (sum, d) =>
              sum + d.semesters.fold<int>(0, (s, sem) => s + sem.subjects.length),
        );
        final totalEnrollments = store.courses.fold<int>(
          0,
          (sum, c) => sum + c.enrolledStudentIds.length,
        );
        final presentOrLate = store.attendanceRecords
            .where((a) => a.status == 'present' || a.status == 'late')
            .length;
        final attendanceRate = store.attendanceRecords.isEmpty
            ? 0
            : (presentOrLate * 100 / store.attendanceRecords.length).round();

        return Scaffold(
          backgroundColor: AppColors.background,
          body: Column(
            children: [
              const AppGradientHeader(
                title: 'Reports & Analytics',
                subtitle: 'Live overview of campus activity',
                gradientColors: AppGradientHeader.adminGradient,
                icon: Icons.analytics_rounded,
              ),
              Expanded(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 820),
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(18, 20, 18, 32),
                      children: [
                        const SectionHeader(
                          title: 'User Accounts',
                          accentColor: AppColors.adminPrimary,
                        ),
                        Row(
                          children: [
                            Expanded(
                              child: _metricCard(
                                'Students',
                                '${store.students.length}',
                                Icons.school_rounded,
                                AppColors.primary,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _metricCard(
                                'Teachers',
                                '${store.teachers.length}',
                                Icons.co_present_rounded,
                                AppColors.secondary,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _metricCard(
                                'Admins',
                                '${store.users.where((u) => u.isAdmin).length}',
                                Icons.admin_panel_settings_rounded,
                                AppColors.adminPrimary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 22),
                        const SectionHeader(
                          title: 'Academic Structure',
                          accentColor: AppColors.adminPrimary,
                        ),
                        AppCard(
                          margin: EdgeInsets.zero,
                          child: Column(
                            children: [
                              _reportRow(
                                'Departments',
                                '${departments.length}',
                                AppColors.adminPrimary,
                              ),
                              const Divider(color: AppColors.divider),
                              _reportRow(
                                'Semesters Configured',
                                '$semesterCount',
                                AppColors.primary,
                              ),
                              const Divider(color: AppColors.divider),
                              _reportRow(
                                'Subjects Configured',
                                '$subjectCount',
                                AppColors.secondary,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 22),
                        const SectionHeader(
                          title: 'Classroom Engagement',
                          accentColor: AppColors.adminPrimary,
                        ),
                        AppCard(
                          margin: EdgeInsets.zero,
                          child: Column(
                            children: [
                              _reportRow(
                                'Active Courses',
                                '${store.courses.length}',
                                AppColors.primary,
                              ),
                              const Divider(color: AppColors.divider),
                              _reportRow(
                                'Total Course Enrollments',
                                '$totalEnrollments',
                                AppColors.teal,
                              ),
                              const Divider(color: AppColors.divider),
                              _reportRow(
                                'Assignments / Submissions',
                                '${store.assignments.length} / ${store.submissions.length}',
                                AppColors.warningDark,
                              ),
                              const Divider(color: AppColors.divider),
                              _reportRow(
                                'Quizzes / Attempts',
                                '${store.quizzes.length} / ${store.quizResults.length}',
                                AppColors.purple,
                              ),
                              const Divider(color: AppColors.divider),
                              _reportRow(
                                'Recorded Attendance Health',
                                '$attendanceRate% (${store.attendanceRecords.length} entries)',
                                AppColors.successDark,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _metricCard(
    String label,
    String value,
    IconData icon,
    Color color,
  ) {
    return AppCard(
      margin: EdgeInsets.zero,
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
      child: Column(
        children: [
          IconBadge(icon: icon, color: color, size: 42, iconSize: 22),
          const SizedBox(height: 10),
          Text(
            value,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _reportRow(String label, String value, Color valueColor) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w500,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: valueColor,
            ),
          ),
        ],
      ),
    );
  }
}

