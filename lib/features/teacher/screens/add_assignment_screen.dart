import 'package:flutter/material.dart';
import 'package:study_mate/core/theme/app_colors.dart';
import 'package:study_mate/core/utils/date_formatter.dart';
import 'package:study_mate/core/utils/ui_helper.dart';
import 'package:study_mate/core/widgets/academic_picker.dart';
import 'package:study_mate/core/widgets/custom_app_bar.dart';
import 'package:study_mate/core/widgets/custom_button.dart';
import 'package:study_mate/core/widgets/custom_card.dart';
import 'package:study_mate/core/widgets/custom_text_field.dart';
import 'package:study_mate/core/services/supabase_service.dart';
import 'package:study_mate/Services/notification_service.dart';
import 'package:study_mate/features/teacher/widgets/teacher_course_picker.dart';

class AddAssignmentScreen extends StatefulWidget {
  const AddAssignmentScreen({super.key});

  @override
  State<AddAssignmentScreen> createState() => _AddAssignmentScreenState();
}

class _AddAssignmentScreenState extends State<AddAssignmentScreen> {
  final TextEditingController _titleCtrl = TextEditingController();
  final TextEditingController _descCtrl = TextEditingController();

  List<Map<String, String>> _courses = [];
  String? _courseId;
  String? _department;
  int? _semester;
  String? _section;
  DateTime? _due;

  bool _loadingCourses = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _loadCourses();
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadCourses() async {
    try {
      final list = await loadTeacherCourses();
      if (!mounted) return;
      setState(() {
        _courses = list;
        _loadingCourses = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loadingCourses = false);
      UiHelper.showSnackBar(context, 'Could not load courses: $e');
    }
  }

  Future<void> _pickDue() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: _due ?? now.add(const Duration(days: 7)),
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 2),
    );
    if (date == null || !mounted) return;

    final time = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 23, minute: 59),
    );
    if (time == null || !mounted) return;

    setState(() {
      _due = DateTime(date.year, date.month, date.day, time.hour, time.minute);
    });
  }

  Future<void> _save() async {
    final title = _titleCtrl.text.trim();
    final description = _descCtrl.text.trim();

    if (_courseId == null) {
      UiHelper.showSnackBar(context, 'Please select a course.');
      return;
    }
    if (_department == null || _semester == null || _section == null) {
      UiHelper.showSnackBar(
        context,
        'Please select department, semester and section.',
      );
      return;
    }
    if (title.isEmpty) {
      UiHelper.showSnackBar(context, 'Please enter a title.');
      return;
    }
    if (_due == null) {
      UiHelper.showSnackBar(context, 'Please choose a due date.');
      return;
    }

    final teacherId = SupabaseService.currentUserId;
    if (teacherId == null) {
      UiHelper.showSnackBar(context, 'Please log in again.');
      return;
    }

    setState(() => _saving = true);
    try {
      final course = _courses.firstWhere((item) => item['id'] == _courseId);
      final teacherName = SupabaseService.client.auth.currentUser
              ?.userMetadata?['name']
              ?.toString() ??
          'Teacher';

      final assignment = await SupabaseService.client
          .from('assignments')
          .insert({
            'title': title,
            'description': description,
            'courseId': _courseId,
            'course_id': _courseId,
            'courseName': course['name'] ?? 'Course',
            'course_name': course['name'] ?? 'Course',
            'dueDate': _due!.toIso8601String(),
            'due_date': _due!.toIso8601String(),
            'teacherId': teacherId,
            'teacher_id': teacherId,
            'department': _department,
            'semester': _semester.toString(),
            'section': _section,
          })
          .select('id')
          .single();

      final assignmentId = assignment['id'].toString();
      final notificationCount = await NotificationService.broadcastToAudience(
        department: _department!,
        semester: _semester.toString(),
        section: _section,
        title: 'New assignment: $title',
        message:
            '$teacherName assigned $title in ${course['name'] ?? 'your course'}. Due: ${DateFormatter.fullDate(_due!)}.',
        type: 'assignment',
        relatedId: assignmentId,
      );

      if (!mounted) return;
      UiHelper.showSnackBar(
        context,
        notificationCount > 0
            ? 'Assignment created. $notificationCount student(s) notified.'
            : 'Assignment created, but no matching students were found.',
        isSuccess: true,
      );
      Navigator.pop(context, true);
    } catch (error) {
      if (mounted) {
        UiHelper.showSnackBar(
          context,
          'Could not create assignment: $error',
          isSuccess: false,
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.teacherBackground,
      body: Column(
        children: [
          const AppGradientHeader(
            title: 'New Assignment',
            gradientColors: AppGradientHeader.teacherGradient,
            icon: Icons.assignment_rounded,
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(18, 22, 18, 30),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const FormFieldLabel(text: 'Course'),
                  TeacherCourseField(
                    loading: _loadingCourses,
                    courses: _courses,
                    selectedCourseId: _courseId,
                    onChanged: (v) => setState(() => _courseId = v),
                  ),
                  const SizedBox(height: 18),
                  const FormFieldLabel(text: 'Department, semester & section'),
                  AcademicPicker(
                    accent: AppColors.secondary,
                    department: _department,
                    semester: _semester,
                    section: _section,
                    onDepartment: (v) => setState(() => _department = v),
                    onSemester: (v) => setState(() => _semester = v),
                    onSection: (v) => setState(() => _section = v),
                  ),
                  const SizedBox(height: 18),
                  const FormFieldLabel(text: 'Title'),
                  AppTextField(
                    controller: _titleCtrl,
                    hint: 'e.g. Assignment 1: Linked Lists',
                    focusColor: AppColors.secondary,
                  ),
                  const SizedBox(height: 18),
                  const FormFieldLabel(text: 'Description'),
                  AppTextField(
                    controller: _descCtrl,
                    hint: 'Instructions for students (optional)',
                    maxLines: 4,
                    focusColor: AppColors.secondary,
                  ),
                  const SizedBox(height: 18),
                  const FormFieldLabel(text: 'Due date'),
                  InkWell(
                    onTap: _pickDue,
                    borderRadius: BorderRadius.circular(15),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 15,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(15),
                        border: Border.all(color: AppColors.borderLight),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.event_rounded,
                            color: AppColors.secondary,
                            size: 21,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              _due == null
                                  ? 'Choose date & time'
                                  : DateFormatter.dateWithTime(context, _due!),
                              style: TextStyle(
                                fontSize: 14,
                                color: _due == null
                                    ? AppColors.textSecondary
                                    : AppColors.textPrimary,
                              ),
                            ),
                          ),
                          const Icon(
                            Icons.keyboard_arrow_down_rounded,
                            color: AppColors.textSecondary,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),
                  AppButton(
                    label: 'Create Assignment',
                    backgroundColor: AppColors.secondary,
                    isLoading: _saving,
                    onPressed: _save,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
