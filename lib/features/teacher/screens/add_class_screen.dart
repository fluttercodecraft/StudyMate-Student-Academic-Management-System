import 'package:flutter/material.dart';
import 'package:study_mate/core/constants/app_constants.dart';
import 'package:study_mate/core/services/supabase_auth_compat.dart';
import 'package:study_mate/core/services/supabase_database.dart';
import 'package:study_mate/core/theme/app_colors.dart';
import 'package:study_mate/core/utils/date_formatter.dart';
import 'package:study_mate/core/utils/ui_helper.dart';
import 'package:study_mate/core/widgets/academic_picker.dart';
import 'package:study_mate/core/widgets/custom_app_bar.dart';
import 'package:study_mate/core/widgets/custom_button.dart';
import 'package:study_mate/core/widgets/custom_card.dart';
import 'package:study_mate/core/widgets/custom_text_field.dart';
import 'package:study_mate/features/teacher/widgets/teacher_course_picker.dart';
import 'package:study_mate/services/notification_service.dart';

class AddClassScreen extends StatefulWidget {
  const AddClassScreen({super.key});

  @override
  State<AddClassScreen> createState() => _AddClassScreenState();
}

class _AddClassScreenState extends State<AddClassScreen> {
  final _roomCtrl = TextEditingController();

  List<Map<String, String>> _courses = [];
  String? _courseId;
  DateTime? _date;
  TimeOfDay? _start;
  TimeOfDay? _end;
  int _weeks = 1;
  String? _dept;
  int? _sem;
  String? _section;
  bool _loadingCourses = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _loadCourses();
  }

  @override
  void dispose() {
    _roomCtrl.dispose();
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

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: _date ?? now,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 2),
    );
    if (d != null) setState(() => _date = d);
  }

  Future<void> _pickTime(bool isStart) async {
    final t = await showTimePicker(
      context: context,
      initialTime: (isStart ? _start : _end) ??
          (isStart
              ? const TimeOfDay(hour: 9, minute: 0)
              : const TimeOfDay(hour: 10, minute: 0)),
    );
    if (t == null) return;
    setState(() {
      if (isStart) {
        _start = t;
      } else {
        _end = t;
      }
    });
  }

  Future<void> _save() async {
    final dept = _dept;
    final sem = _sem;
    final section = _section;
    if (_courseId == null) {
      return UiHelper.showSnackBar(context, 'Please select a course.');
    }
    if (dept == null || sem == null || section == null) {
      return UiHelper.showSnackBar(
        context,
        'Please choose department, semester and section.',
      );
    }
    if (_date == null) {
      return UiHelper.showSnackBar(context, 'Please choose the date.');
    }
    if (_start == null || _end == null) {
      return UiHelper.showSnackBar(
        context,
        'Please choose the start and end time.',
      );
    }

    final startMin = _start!.hour * 60 + _start!.minute;
    final endMin = _end!.hour * 60 + _end!.minute;
    if (endMin <= startMin) {
      return UiHelper.showSnackBar(
        context,
        'End time must be after the start time.',
      );
    }

    final user = SupabaseAuthCompat.instance.currentUser;
    if (user == null) {
      return UiHelper.showSnackBar(context, 'Please log in again.');
    }

    setState(() => _saving = true);

    try {
      final course = _courses.firstWhere((c) => c['id'] == _courseId);
      var teacher = course['teacher'] ?? '';
      if (teacher.isEmpty) {
        final n = await SupabaseDatabase.instance
            .ref('users/${user.uid}/name')
            .get();
        teacher = n.value?.toString() ?? user.displayName ?? 'Teacher';
      }

      final root = SupabaseDatabase.instance.ref();
      final d = _date!;
      final updates = <String, Object?>{};

      for (var w = 0; w < _weeks; w++) {
        final id = root.child('classes').push().key!;
        final start = DateTime(
          d.year,
          d.month,
          d.day + 7 * w,
          _start!.hour,
          _start!.minute,
        );
        final end = DateTime(
          d.year,
          d.month,
          d.day + 7 * w,
          _end!.hour,
          _end!.minute,
        );

        updates['classes/$id'] = {
          'classId': id,
          'courseId': _courseId,
          'subject': course['name'],
          'teacher': teacher,
          'room': _roomCtrl.text.trim(),
          'department': dept,
          'semester': sem,
          'section': section,
          'startAt': start.millisecondsSinceEpoch,
          'endAt': end.millisecondsSinceEpoch,
          'teacherId': user.uid,
          'createdAt': ServerValue.timestamp,
        };
      }

      await root.update(updates);
      NotificationService.broadcastToAudience(
        semester: sem.toString(),
        department: dept,
        section: section,
        title: 'New Class Scheduled: ${course['name']}',
        message:
            'A new class session has been scheduled in room ${_roomCtrl.text.trim()}.',
        type: 'class',
      );

      if (!mounted) return;
      UiHelper.showSnackBar(
        context,
        _weeks == 1 ? 'Class scheduled.' : '$_weeks weekly classes scheduled.',
        isSuccess: true,
      );
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      UiHelper.showSnackBar(context, 'Could not save: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.teacherBackground,
      body: Column(
        children: [
          const AppGradientHeader(
            title: 'Schedule Class',
            gradientColors: AppGradientHeader.teacherGradient,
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
                    department: _dept,
                    semester: _sem,
                    section: _section,
                    onDepartment: (v) => setState(() => _dept = v),
                    onSemester: (v) => setState(() => _sem = v),
                    onSection: (v) => setState(() => _section = v),
                  ),
                  const SizedBox(height: 18),
                  const FormFieldLabel(text: 'Date'),
                  _pickerTile(
                    Icons.event_rounded,
                    _date == null
                        ? 'Choose date'
                        : DateFormatter.dayFull(_date!),
                    _date != null,
                    _pickDate,
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const FormFieldLabel(text: 'Starts'),
                            _pickerTile(
                              Icons.schedule_rounded,
                              _start?.format(context) ?? 'Start',
                              _start != null,
                              () => _pickTime(true),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const FormFieldLabel(text: 'Ends'),
                            _pickerTile(
                              Icons.schedule_rounded,
                              _end?.format(context) ?? 'End',
                              _end != null,
                              () => _pickTime(false),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  const FormFieldLabel(text: 'Room'),
                  AppTextField(
                    controller: _roomCtrl,
                    hint: 'e.g. 204 (optional)',
                    focusColor: AppColors.secondary,
                    isDense: true,
                  ),
                  const SizedBox(height: 18),
                  const FormFieldLabel(text: 'Repeat weekly'),
                  _weeksStepper(),
                  const SizedBox(height: 28),
                  AppButton(
                    label: 'Schedule Class',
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

  Widget _weeksStepper() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: _weeks > 1 ? () => setState(() => _weeks--) : null,
            icon: const Icon(Icons.remove_circle_outline_rounded),
            color: AppColors.secondary,
          ),
          Expanded(
            child: Column(
              children: [
                Text(
                  _weeks == 1 ? 'Just once' : 'Every week for $_weeks weeks',
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                    color: AppColors.teacherDark,
                  ),
                ),
                if (_weeks > 1)
                  const Text(
                    'Creates one class per week',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 11,
                    ),
                  ),
              ],
            ),
          ),
          IconButton(
            onPressed: _weeks < AppConstants.maxWeeklyClassRepeats
                ? () => setState(() => _weeks++)
                : null,
            icon: const Icon(Icons.add_circle_outline_rounded),
            color: AppColors.secondary,
          ),
        ],
      ),
    );
  }

  Widget _pickerTile(
    IconData icon,
    String text,
    bool filled,
    VoidCallback onTap,
  ) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(13),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: AppColors.borderLight),
        ),
        child: Row(
          children: [
            Icon(icon, color: AppColors.secondary, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                text,
                style: TextStyle(
                  fontSize: 14,
                  color:
                      filled ? AppColors.teacherDark : AppColors.textSecondary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
