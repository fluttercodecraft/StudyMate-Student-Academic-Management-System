import 'package:flutter/material.dart';
import 'package:study_mate/core/theme/app_colors.dart';
import 'package:study_mate/core/utils/date_formatter.dart';
import 'package:study_mate/core/utils/ui_helper.dart';
import 'package:study_mate/core/widgets/custom_app_bar.dart';
import 'package:study_mate/core/widgets/custom_button.dart';
import 'package:study_mate/core/widgets/custom_card.dart';
import 'package:study_mate/core/widgets/custom_text_field.dart';
import 'package:study_mate/core/services/supabase_service.dart';
import 'package:study_mate/features/teacher/widgets/teacher_course_picker.dart';
import 'package:study_mate/models/quiz.dart';

class _Draft {
  final q = TextEditingController();
  final opts = List.generate(4, (_) => TextEditingController());
  int correct = 0;

  void dispose() {
    q.dispose();
    for (final c in opts) {
      c.dispose();
    }
  }
}

class AddQuizScreen extends StatefulWidget {
  const AddQuizScreen({super.key});

  @override
  State<AddQuizScreen> createState() => _AddQuizScreenState();
}

class _AddQuizScreenState extends State<AddQuizScreen> {
  final _titleCtrl = TextEditingController();
  final _durationCtrl = TextEditingController(text: '10');
  final List<_Draft> _drafts = [_Draft()];

  List<Map<String, String>> _courses = [];
  String? _courseId;
  DateTime? _date;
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
    _durationCtrl.dispose();
    for (final d in _drafts) {
      d.dispose();
    }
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
    final date = await showDatePicker(
      context: context,
      initialDate: _date ?? now,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 2),
    );
    if (date == null || !mounted) return;

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(now.add(const Duration(hours: 1))),
    );
    if (time == null) return;

    setState(() {
      _date = DateTime(date.year, date.month, date.day, time.hour, time.minute);
    });
  }

  Future<void> _save() async {
    final title = _titleCtrl.text.trim();
    final minutes = int.tryParse(_durationCtrl.text.trim());

    if (_courseId == null) {
      return UiHelper.showSnackBar(context, 'Please select a course.');
    }
    if (title.isEmpty) {
      return UiHelper.showSnackBar(context, 'Please enter a quiz title.');
    }
    if (_date == null) {
      return UiHelper.showSnackBar(context, 'Please choose the quiz date.');
    }
    if (minutes == null || minutes <= 0) {
      return UiHelper.showSnackBar(
        context,
        'Please enter a valid duration in minutes.',
      );
    }

    for (var i = 0; i < _drafts.length; i++) {
      final d = _drafts[i];
      if (d.q.text.trim().isEmpty ||
          d.opts.any((c) => c.text.trim().isEmpty)) {
        return UiHelper.showSnackBar(
          context,
          'Question ${i + 1}: fill in the question and all 4 options.',
        );
      }
    }

    final teacherId = SupabaseService.currentUserId;
    if (teacherId == null) {
      return UiHelper.showSnackBar(context, 'Please log in again.');
    }

    setState(() => _saving = true);
    try {
      final course = _courses.firstWhere((c) => c['id'] == _courseId);
      final questions = _drafts.map((draft) {
        final options = draft.opts.map((controller) => controller.text.trim()).toList();
        return {
          'question': draft.q.text.trim(),
          'options': options,
          'correctIndex': draft.correct,
          'correct_index': draft.correct,
        };
      }).toList();

      await SupabaseService.client.from('quizzes').insert({
        'title': title,
        'courseId': _courseId,
        'course_id': _courseId,
        'courseName': course['name'] ?? 'Course',
        'course_name': course['name'] ?? 'Course',
        'date': _date!.toIso8601String(),
        'durationMinutes': minutes,
        'duration_minutes': minutes,
        'questionCount': questions.length,
        'question_count': questions.length,
        'teacherId': teacherId,
        'teacher_id': teacherId,
        'questions': questions,
      });

      if (!mounted) return;
      UiHelper.showSnackBar(context, 'Quiz created.', isSuccess: true);
      Navigator.pop(context, true);
    } catch (error) {
      if (mounted) {
        UiHelper.showSnackBar(
          context,
          'Could not create quiz: $error',
          isSuccess: false,
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

    if (!mounted) return;
    setState(() => _saving = false);
    UiHelper.showSnackBar(context, 'Quiz created.', isSuccess: true);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.teacherBackground,
      body: Column(
        children: [
          const AppGradientHeader(
            title: 'New Quiz',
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
                  const FormFieldLabel(text: 'Quiz title'),
                  AppTextField(
                    controller: _titleCtrl,
                    hint: 'e.g. Quiz 1: Arrays',
                    focusColor: AppColors.secondary,
                    isDense: true,
                  ),
                  const SizedBox(height: 18),
                  const FormFieldLabel(text: 'Date & time'),
                  _dateField(),
                  const SizedBox(height: 18),
                  const FormFieldLabel(text: 'Duration (minutes)'),
                  AppTextField(
                    controller: _durationCtrl,
                    hint: '10',
                    keyboardType: TextInputType.number,
                    focusColor: AppColors.secondary,
                    isDense: true,
                  ),
                  const SizedBox(height: 26),
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Questions',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: AppColors.teacherDark,
                          ),
                        ),
                      ),
                      Text(
                        '${_drafts.length} added',
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  for (var i = 0; i < _drafts.length; i++) _questionCard(i),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: OutlinedButton.icon(
                      onPressed: () => setState(() => _drafts.add(_Draft())),
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('Add question'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.secondary,
                        side: const BorderSide(color: AppColors.secondary),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 26),
                  AppButton(
                    label: 'Create Quiz',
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

  Widget _questionCard(int i) {
    final d = _drafts[i];
    return AppCard(
      margin: const EdgeInsets.only(bottom: 14),
      hasShadow: false,
      borderColor: AppColors.borderLight,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.secondary.withValues(alpha: .1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'Question ${i + 1}',
                  style: const TextStyle(
                    color: AppColors.secondary,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
              const Spacer(),
              if (_drafts.length > 1)
                IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: () => setState(() => _drafts.removeAt(i).dispose()),
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    color: AppColors.error,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          AppTextField(
            controller: d.q,
            hint: 'Type the question',
            maxLines: 2,
            focusColor: AppColors.secondary,
            isDense: true,
          ),
          const SizedBox(height: 12),
          const Text(
            'Options (tap the circle to mark the correct answer)',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 11.5),
          ),
          const SizedBox(height: 8),
          for (var o = 0; o < 4; o++)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => setState(() => d.correct = o),
                    child: Icon(
                      d.correct == o
                          ? Icons.check_circle_rounded
                          : Icons.radio_button_unchecked_rounded,
                      color: d.correct == o
                          ? AppColors.success
                          : AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: AppTextField(
                      controller: d.opts[o],
                      hint: 'Option ${'ABCD'[o]}',
                      focusColor: AppColors.secondary,
                      isDense: true,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _dateField() {
    return InkWell(
      onTap: _pickDate,
      borderRadius: BorderRadius.circular(13),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(13),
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
                _date == null
                    ? 'Choose date & time'
                    : DateFormatter.dateWithTime(context, _date!),
                style: TextStyle(
                  fontSize: 14,
                  color: _date == null
                      ? AppColors.textSecondary
                      : AppColors.teacherDark,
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
    );
  }
}
