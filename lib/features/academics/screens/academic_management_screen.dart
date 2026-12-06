import 'package:flutter/material.dart';
import 'package:study_mate/core/theme/app_colors.dart';
import 'package:study_mate/core/utils/ui_helper.dart';
import 'package:study_mate/core/widgets/custom_app_bar.dart';
import 'package:study_mate/core/widgets/custom_button.dart';
import 'package:study_mate/core/widgets/custom_card.dart';
import 'package:study_mate/core/widgets/empty_state.dart';
import 'package:study_mate/data/department_data.dart';
import 'package:study_mate/data/dummy_data.dart';
import 'package:study_mate/features/academics/widgets/department_dialog.dart';
import 'package:study_mate/features/academics/widgets/semester_dialog.dart';
import 'package:study_mate/features/academics/widgets/subject_dialog.dart';
import 'package:study_mate/models/department.dart';
import 'package:study_mate/models/semester.dart';
import 'package:study_mate/models/subject.dart';

/// Department -> Semester -> Subjects academic browser & management screen.
///
/// Students and teachers have read-only access; administrators get full
/// Add, Edit, and Delete controls with confirmations.
class AcademicManagementScreen extends StatefulWidget {
  final bool? canManageOverride;

  const AcademicManagementScreen({super.key, this.canManageOverride});

  @override
  State<AcademicManagementScreen> createState() =>
      _AcademicManagementScreenState();
}

class _AcademicManagementScreenState extends State<AcademicManagementScreen> {
  final DepartmentData _academicRepo = DepartmentData.instance;

  String? _selectedDepartmentId;
  String? _selectedSpecialization;
  String? _selectedSemesterId;

  bool get _canManage =>
      widget.canManageOverride ??
      (AppDataStore.instance.currentUser?.isAdmin ?? false);

  List<Color> get _headerColors {
    if (_canManage) return AppGradientHeader.adminGradient;
    if (AppDataStore.instance.currentUser?.isTeacher ?? false) {
      return AppGradientHeader.teacherGradient;
    }
    return const [AppColors.primary, AppColors.primaryDark];
  }

  Color get _accent {
    if (_canManage) return AppColors.adminPrimary;
    if (AppDataStore.instance.currentUser?.isTeacher ?? false) {
      return AppColors.secondary;
    }
    return AppColors.primary;
  }

  Future<void> _confirmDeleteDepartment(Department dept) async {
    final ok = await UiHelper.confirmDialog(
      context,
      title: 'Delete Department?',
      message:
          'Deleting "${dept.name}" will also remove its ${dept.semesters.length} semester(s) and all subjects inside them.',
      confirmLabel: 'Delete',
      isDestructive: true,
    );
    if (!ok) return;
    _academicRepo.deleteDepartment(dept.id);
    setState(() {
      if (_selectedDepartmentId == dept.id) {
        _selectedDepartmentId = null;
        _selectedSpecialization = null;
        _selectedSemesterId = null;
      }
    });
  }

  Future<void> _confirmDeleteSemester(Semester sem) async {
    final ok = await UiHelper.confirmDialog(
      context,
      title: 'Delete ${sem.title}?',
      message:
          'Deleting ${sem.title} will remove all ${sem.subjects.length} subject(s) in this semester.',
      confirmLabel: 'Delete',
      isDestructive: true,
    );
    if (!ok) return;
    _academicRepo.deleteSemester(sem.id);
    setState(() {
      if (_selectedSemesterId == sem.id) _selectedSemesterId = null;
    });
  }

  Future<void> _confirmDeleteSubject(Subject subject) async {
    final ok = await UiHelper.confirmDialog(
      context,
      title: 'Delete Subject?',
      message: 'Remove "${subject.name}" from this semester?',
      confirmLabel: 'Delete',
      isDestructive: true,
    );
    if (!ok) return;
    _academicRepo.deleteSubject(subject.id);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _academicRepo,
      builder: (context, _) {
        final departments = _academicRepo.getDepartments();
        Department? selectedDept;
        if (_selectedDepartmentId != null) {
          selectedDept = _academicRepo.getDepartmentById(_selectedDepartmentId!);
        }
        selectedDept ??= departments.isNotEmpty ? departments.first : null;

        final specializations = selectedDept?.specializations ?? const [];
        final activeSpec = specializations.isEmpty
            ? null
            : (specializations.contains(_selectedSpecialization)
                ? _selectedSpecialization
                : specializations.first);

        final semesters = selectedDept == null
            ? const <Semester>[]
            : _academicRepo.getSemesters(
                selectedDept.id,
                specialization: activeSpec,
              );

        Semester? selectedSem;
        if (_selectedSemesterId != null) {
          for (final s in semesters) {
            if (s.id == _selectedSemesterId) {
              selectedSem = s;
              break;
            }
          }
        }
        selectedSem ??= semesters.isNotEmpty ? semesters.first : null;

        final subjects = (selectedDept == null || selectedSem == null)
            ? const <Subject>[]
            : _academicRepo.getSubjects(selectedDept.id, selectedSem.id);

        return Scaffold(
          backgroundColor: AppColors.background,
          body: Column(
            children: [
              AppGradientHeader(
                title: 'Academic Management',
                subtitle: 'Department  →  Semester  →  Subjects',
                gradientColors: _headerColors,
                icon: Icons.account_balance_rounded,
              ),
              Expanded(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 880),
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(18, 18, 18, 40),
                      children: [
                        _prospectusBanner(),
                        const SizedBox(height: 18),
                        SectionHeader(
                          title: 'Select Department',
                          accentColor: _accent,
                          trailing: _canManage
                              ? TextButton.icon(
                                  onPressed: () =>
                                      showDepartmentDialog(context),
                                  icon: const Icon(Icons.add_rounded, size: 18),
                                  label: const Text('Add Department'),
                                )
                              : null,
                        ),
                        if (departments.isEmpty)
                          EmptyState(
                            compact: true,
                            icon: Icons.account_balance_outlined,
                            title: 'No departments found',
                            message: _canManage
                                ? 'Add a department to begin structuring academics.'
                                : 'Departments have not been added yet.',
                            actionLabel: _canManage ? 'Add Department' : null,
                            onAction: _canManage
                                ? () => showDepartmentDialog(context)
                                : null,
                          )
                        else
                          _departmentList(departments, selectedDept!),
                        if (selectedDept != null) ...[
                          const SizedBox(height: 22),
                          if (specializations.isNotEmpty) ...[
                            SectionHeader(
                              title: 'Curriculum Option / Stream',
                              accentColor: _accent,
                            ),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: specializations.map((spec) {
                                return AppFilterChip(
                                  label: spec,
                                  selected: spec == activeSpec,
                                  selectedColor: _accent,
                                  onTap: () => setState(() {
                                    _selectedSpecialization = spec;
                                    _selectedSemesterId = null;
                                  }),
                                );
                              }).toList(),
                            ),
                            const SizedBox(height: 22),
                          ],
                          SectionHeader(
                            title: 'Select Semester',
                            accentColor: _accent,
                            trailing: _canManage
                                ? TextButton.icon(
                                    onPressed: () => showSemesterDialog(
                                      context,
                                      department: selectedDept!,
                                      initialSpecialization: activeSpec,
                                    ),
                                    icon:
                                        const Icon(Icons.add_rounded, size: 18),
                                    label: const Text('Add Semester'),
                                  )
                                : null,
                          ),
                          if (semesters.isEmpty)
                            _emptySemesterCard(
                              context,
                              selectedDept,
                              activeSpec,
                            )
                          else
                            _semesterSelector(semesters, selectedSem!),
                          const SizedBox(height: 24),
                          if (selectedSem != null) ...[
                            SectionHeader(
                              title: 'Subjects (${selectedSem.title})',
                              accentColor: _accent,
                              trailing: _canManage
                                  ? TextButton.icon(
                                      onPressed: () => showSubjectDialog(
                                        context,
                                        department: selectedDept!,
                                        semester: selectedSem!,
                                      ),
                                      icon: const Icon(
                                        Icons.add_rounded,
                                        size: 18,
                                      ),
                                      label: const Text('Add Subject'),
                                    )
                                  : null,
                            ),
                            if (subjects.isEmpty)
                              AppCard(
                                margin: EdgeInsets.zero,
                                child: Column(
                                  children: [
                                    const Icon(
                                      Icons.menu_book_outlined,
                                      color: AppColors.mutedIcon,
                                      size: 36,
                                    ),
                                    const SizedBox(height: 8),
                                    const Text(
                                      'No subjects available for this semester.',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                    if (_canManage) ...[
                                      const SizedBox(height: 14),
                                      SizedBox(
                                        width: 200,
                                        child: AppButton(
                                          label: 'Add Subject',
                                          icon: Icons.add_rounded,
                                          height: 44,
                                          backgroundColor: _accent,
                                          onPressed: () => showSubjectDialog(
                                            context,
                                            department: selectedDept!,
                                            semester: selectedSem!,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              )
                            else
                              ListView.builder(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount: subjects.length,
                                itemBuilder: (_, index) =>
                                    _subjectCard(subjects[index], index),
                              ),
                          ],
                        ],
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

  Widget _prospectusBanner() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.info_outline_rounded,
            color: AppColors.primary,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'UET Mardan 2023–24 curriculum status: 7 official departments initialized. Semesters and subjects remain unpopulated until the prospectus PDF is added to the workspace'
              '${_canManage ? ' (or managed below).' : '.'}',
              style: const TextStyle(
                color: AppColors.primaryDark,
                fontSize: 12.5,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _departmentList(
    List<Department> departments,
    Department selectedDept,
  ) {
    return Column(
      children: List.generate(departments.length, (index) {
        final dept = departments[index];
        final isSelected = dept.id == selectedDept.id;

        return AppCard(
          onTap: () => setState(() {
            _selectedDepartmentId = dept.id;
            _selectedSpecialization = dept.specializations.isEmpty
                ? null
                : dept.specializations.first;
            _selectedSemesterId = null;
          }),
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(14),
          color: isSelected
              ? _accent.withValues(alpha: 0.08)
              : AppColors.surface,
          borderColor: isSelected ? _accent : AppColors.border,
          hasShadow: false,
          child: Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: isSelected ? _accent : AppColors.primaryLight,
                child: Text(
                  '${index + 1}',
                  style: TextStyle(
                    color: isSelected ? AppColors.surface : AppColors.primary,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      dept.name,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14.5,
                        color: isSelected ? _accent : AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      dept.semesters.isEmpty
                          ? 'Curriculum unavailable (awaiting prospectus PDF)'
                          : '${dept.semesters.length} semester(s)',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              if (_canManage) ...[
                IconButton(
                  tooltip: 'Edit department',
                  icon: const Icon(Icons.edit_outlined, size: 19),
                  color: AppColors.textSecondary,
                  onPressed: () =>
                      showDepartmentDialog(context, existing: dept),
                ),
                IconButton(
                  tooltip: 'Delete department',
                  icon: const Icon(Icons.delete_outline_rounded, size: 19),
                  color: AppColors.error,
                  onPressed: () => _confirmDeleteDepartment(dept),
                ),
              ] else
                Icon(
                  isSelected
                      ? Icons.check_circle_rounded
                      : Icons.chevron_right_rounded,
                  color: isSelected ? _accent : AppColors.textSecondary,
                ),
            ],
          ),
        );
      }),
    );
  }

  Widget _emptySemesterCard(
    BuildContext context,
    Department dept,
    String? spec,
  ) {
    return AppCard(
      margin: EdgeInsets.zero,
      child: Column(
        children: [
          const Icon(
            Icons.timeline_rounded,
            color: AppColors.mutedIcon,
            size: 36,
          ),
          const SizedBox(height: 8),
          Text(
            'Semester curriculum unavailable for ${dept.name}'
            '${spec == null ? '' : ' ($spec)'}.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'No semesters have been imported from the prospectus PDF yet.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textSecondary, fontSize: 12.5),
          ),
          if (_canManage) ...[
            const SizedBox(height: 14),
            SizedBox(
              width: 210,
              child: AppButton(
                label: 'Add Semester',
                icon: Icons.add_rounded,
                height: 44,
                backgroundColor: _accent,
                onPressed: () => showSemesterDialog(
                  context,
                  department: dept,
                  initialSpecialization: spec,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _semesterSelector(List<Semester> semesters, Semester selectedSem) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: semesters.map((sem) {
            return AppFilterChip(
              label: '${sem.title} (${sem.subjects.length})',
              selected: sem.id == selectedSem.id,
              selectedColor: _accent,
              onTap: () => setState(() => _selectedSemesterId = sem.id),
            );
          }).toList(),
        ),
        if (_canManage) ...[
          const SizedBox(height: 10),
          Row(
            children: [
              TextButton.icon(
                onPressed: () => showSemesterDialog(
                  context,
                  department: _academicRepo.getDepartmentById(
                    _selectedDepartmentId ??
                        _academicRepo.getDepartments().first.id,
                  )!,
                  existing: selectedSem,
                ),
                icon: const Icon(Icons.edit_outlined, size: 16),
                label: Text('Edit ${selectedSem.title}'),
              ),
              TextButton.icon(
                onPressed: () => _confirmDeleteSemester(selectedSem),
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  size: 16,
                  color: AppColors.error,
                ),
                label: Text(
                  'Delete ${selectedSem.title}',
                  style: const TextStyle(color: AppColors.error),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _subjectCard(Subject subject, int index) {
    final (Color badgeColor, Color badgeBg) = switch (subject.type) {
      SubjectType.theory => (AppColors.primary, AppColors.primaryLight),
      SubjectType.lab => (AppColors.teal, AppColors.adminLight),
      SubjectType.elective => (AppColors.purple, AppColors.purpleLight),
    };

    return AppCard(
      padding: const EdgeInsets.all(14),
      margin: const EdgeInsets.only(bottom: 10),
      hasShadow: false,
      borderColor: AppColors.border,
      child: Row(
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: badgeBg,
            child: Text(
              '${index + 1}',
              style: TextStyle(
                color: badgeColor,
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  subject.name,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14.5,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    _pill(subject.type.label, badgeColor, badgeBg),
                    if (subject.code != null && subject.code!.isNotEmpty)
                      _pill(
                        subject.code!,
                        AppColors.textSlate,
                        AppColors.surfaceSoft,
                      ),
                    if (subject.creditHours != null &&
                        subject.creditHours!.isNotEmpty)
                      _pill(
                        '${subject.creditHours!} Cr',
                        AppColors.warningDark,
                        AppColors.warningLight,
                      ),
                  ],
                ),
              ],
            ),
          ),
          if (_canManage) ...[
            IconButton(
              tooltip: 'Edit subject',
              icon: const Icon(Icons.edit_outlined, size: 19),
              color: AppColors.textSecondary,
              onPressed: () {
                final dept = _academicRepo.getDepartmentById(
                  _selectedDepartmentId ??
                      _academicRepo.getDepartments().first.id,
                )!;
                final sems = _academicRepo.getSemesters(
                  dept.id,
                  specialization: _selectedSpecialization,
                );
                final sem = sems.firstWhere(
                  (s) => s.id == _selectedSemesterId,
                  orElse: () => sems.first,
                );
                showSubjectDialog(
                  context,
                  department: dept,
                  semester: sem,
                  existing: subject,
                );
              },
            ),
            IconButton(
              tooltip: 'Delete subject',
              icon: const Icon(Icons.delete_outline_rounded, size: 19),
              color: AppColors.error,
              onPressed: () => _confirmDeleteSubject(subject),
            ),
          ],
        ],
      ),
    );
  }

  Widget _pill(String label, Color color, Color bg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

