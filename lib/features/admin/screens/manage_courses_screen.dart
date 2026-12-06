import 'package:flutter/material.dart';
import 'package:study_mate/core/theme/app_colors.dart';
import 'package:study_mate/core/utils/ui_helper.dart';
import 'package:study_mate/core/widgets/course_card.dart';
import 'package:study_mate/core/widgets/custom_app_bar.dart';
import 'package:study_mate/core/widgets/custom_dropdown.dart';
import 'package:study_mate/core/widgets/custom_text_field.dart';
import 'package:study_mate/core/widgets/empty_state.dart';
import 'package:study_mate/data/dummy_data.dart';
import 'package:study_mate/models/course.dart';

/// Admin course directory supporting adding, editing, and deleting courses.
class ManageCoursesScreen extends StatefulWidget {
  const ManageCoursesScreen({super.key});

  @override
  State<ManageCoursesScreen> createState() => _ManageCoursesScreenState();
}

class _ManageCoursesScreenState extends State<ManageCoursesScreen> {
  final AppDataStore _store = AppDataStore.instance;
  String _query = '';

  Future<void> _showCourseDialog({CourseModel? existing}) async {
    final isEditing = existing != null;
    final nameCtrl = TextEditingController(text: existing?.courseName ?? '');
    final codeCtrl = TextEditingController(text: existing?.courseCode ?? '');
    final descCtrl = TextEditingController(text: existing?.description ?? '');
    final teachers = _store.teachers;
    var teacherId = existing?.teacherId ??
        (teachers.isNotEmpty ? teachers.first.id : '');
    final formKey = GlobalKey<FormState>();

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (_, setDialogState) => AlertDialog(
          title: Text(
            isEditing ? 'Edit Course' : 'Add Course',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          content: SizedBox(
            width: 420,
            child: Form(
              key: formKey,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AppTextField(
                      controller: nameCtrl,
                      label: 'Course Name',
                      prefixIcon: Icons.book_rounded,
                      focusColor: AppColors.adminPrimary,
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Enter course name'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    AppTextField(
                      controller: codeCtrl,
                      label: 'Course Code',
                      prefixIcon: Icons.tag_rounded,
                      textCapitalization: TextCapitalization.characters,
                      focusColor: AppColors.adminPrimary,
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Enter course code'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    if (teachers.isNotEmpty) ...[
                      AppDropdown<String>(
                        value: teachers.any((t) => t.id == teacherId)
                            ? teacherId
                            : teachers.first.id,
                        label: 'Assigned Teacher',
                        prefixIcon: Icons.person_outline_rounded,
                        focusColor: AppColors.adminPrimary,
                        items: teachers
                            .map(
                              (t) => DropdownMenuItem(
                                value: t.id,
                                child: Text(t.name),
                              ),
                            )
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setDialogState(() => teacherId = v);
                        },
                      ),
                      const SizedBox(height: 12),
                    ],
                    AppTextField(
                      controller: descCtrl,
                      label: 'Description',
                      maxLines: 3,
                      focusColor: AppColors.adminPrimary,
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
                final teacher = teachers.where((t) => t.id == teacherId).firstOrNull;
                final teacherName = teacher?.name ?? 'Teacher';
                if (isEditing) {
                  _store.updateCourse(
                    existing.copyWith(
                      courseName: nameCtrl.text.trim(),
                      courseCode: codeCtrl.text.trim(),
                      description: descCtrl.text.trim().isEmpty
                          ? 'No description available'
                          : descCtrl.text.trim(),
                      teacherId: teacher?.id ?? existing.teacherId,
                      teacherName: teacherName,
                    ),
                  );
                } else {
                  _store.addCourse(
                    courseName: nameCtrl.text.trim(),
                    courseCode: codeCtrl.text.trim(),
                    description: descCtrl.text.trim().isEmpty
                        ? 'No description available'
                        : descCtrl.text.trim(),
                    teacherId: teacher?.id ?? '',
                    teacherName: teacherName,
                  );
                }
                Navigator.pop(ctx);
                UiHelper.showSnackBar(
                  context,
                  isEditing ? 'Course updated.' : 'Course added.',
                  isSuccess: true,
                );
              },
              child: Text(isEditing ? 'Save Changes' : 'Add Course'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDelete(CourseModel course) async {
    final ok = await UiHelper.confirmDialog(
      context,
      title: 'Delete Course?',
      message: 'Remove "${course.courseName}" (${course.courseCode})?',
      confirmLabel: 'Delete',
      isDestructive: true,
    );
    if (!ok) return;
    _store.deleteCourse(course.id);
    if (mounted) {
      UiHelper.showSnackBar(context, 'Course deleted.', isSuccess: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _store,
      builder: (_, _) {
        final q = _query.trim().toLowerCase();
        final filtered = q.isEmpty
            ? _store.courses
            : _store.courses.where((c) {
                return c.courseName.toLowerCase().contains(q) ||
                    c.courseCode.toLowerCase().contains(q) ||
                    c.teacherName.toLowerCase().contains(q);
              }).toList();

        return Scaffold(
          backgroundColor: AppColors.background,
          floatingActionButton: FloatingActionButton.extended(
            backgroundColor: AppColors.adminPrimary,
            foregroundColor: AppColors.surface,
            onPressed: () => _showCourseDialog(),
            icon: const Icon(Icons.add_rounded),
            label: const Text(
              'Add Course',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          body: Column(
            children: [
              AppGradientHeader(
                title: 'Manage Courses',
                gradientColors: AppGradientHeader.adminGradient,
                icon: Icons.menu_book_rounded,
                bottom: TextField(
                  onChanged: (v) => setState(() => _query = v),
                  style: const TextStyle(fontSize: 14),
                  decoration: InputDecoration(
                    hintText: 'Search courses or instructors...',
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
                child: filtered.isEmpty
                    ? EmptyState(
                        icon: Icons.menu_book_rounded,
                        title: 'No courses found',
                        message: 'Add a course to make it available.',
                        accentColor: AppColors.adminPrimary,
                        actionLabel: 'Add Course',
                        onAction: () => _showCourseDialog(),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(18, 16, 18, 90),
                        itemCount: filtered.length,
                        itemBuilder: (_, index) {
                          final course = filtered[index];
                          return CourseCard(
                            title: course.courseName,
                            code: course.courseCode,
                            description: course.description,
                            instructor: course.teacherName,
                            index: index,
                            onTap: () => _showCourseDialog(existing: course),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  tooltip: 'Edit',
                                  icon: const Icon(Icons.edit_outlined, size: 19),
                                  onPressed: () =>
                                      _showCourseDialog(existing: course),
                                ),
                                IconButton(
                                  tooltip: 'Delete',
                                  icon: const Icon(
                                    Icons.delete_outline_rounded,
                                    size: 19,
                                    color: AppColors.error,
                                  ),
                                  onPressed: () => _confirmDelete(course),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}

