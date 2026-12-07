import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:study_mate/core/theme/app_colors.dart';
import 'package:study_mate/core/utils/date_formatter.dart';
import 'package:study_mate/core/utils/ui_helper.dart';
import 'package:study_mate/core/widgets/assignment_card.dart';
import 'package:study_mate/core/widgets/custom_app_bar.dart';
import 'package:study_mate/core/widgets/custom_button.dart';
import 'package:study_mate/core/widgets/custom_text_field.dart';
import 'package:study_mate/core/widgets/empty_state.dart';
import 'package:study_mate/data/dummy_data.dart';
import 'package:study_mate/models/assignment.dart';

class AssignmentsScreen extends StatefulWidget {
  const AssignmentsScreen({super.key});

  @override
  State<AssignmentsScreen> createState() => _AssignmentsScreenState();
}

class _AssignmentsScreenState extends State<AssignmentsScreen> {
  bool _showPast = false;

  (String, Color, Color) _status(DateTime? due) {
    if (due == null) {
      return ('No due date', AppColors.textSecondary, AppColors.surfaceGrey);
    }
    final now = DateTime.now();
    if (due.isBefore(now)) {
      return ('Overdue', AppColors.errorDark, AppColors.errorLight);
    }
    final days = DateTime(due.year, due.month, due.day)
        .difference(DateTime(now.year, now.month, now.day))
        .inDays;
    if (days == 0) {
      return ('Due today', AppColors.warningDark, AppColors.warningLight);
    }
    if (days == 1) {
      return ('Tomorrow', AppColors.warningDark, AppColors.warningLight);
    }
    return ('$days days left', AppColors.successDark, AppColors.successLight);
  }

  int _byDueAsc(AssignmentModel a, AssignmentModel b) {
    return a.dueDate.compareTo(b.dueDate);
  }

  @override
  Widget build(BuildContext context) {
    final store = AppDataStore.instance;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          const AppGradientHeader(
            title: 'Assignments',
            icon: Icons.assignment_rounded,
          ),
          Expanded(
            child: AnimatedBuilder(
              animation: store,
              builder: (context, _) {
                final user = store.currentUser;
                if (user == null) {
                  return const EmptyState(
                    icon: Icons.lock_outline_rounded,
                    title: 'Please log in again',
                    message: 'Your session has expired.',
                  );
                }

                final now = DateTime.now();
                final all = store.assignments;

                final upcoming = all
                    .where((a) => !a.dueDate.isBefore(now))
                    .toList()
                  ..sort(_byDueAsc);

                final past = all.where((a) => a.dueDate.isBefore(now)).toList()
                  ..sort((a, b) => _byDueAsc(b, a));

                final list = _showPast ? past : upcoming;

                return Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 18, 18, 6),
                      child: Row(
                        children: [
                          AppFilterChip(
                            label: 'Upcoming (${upcoming.length})',
                            selected: !_showPast,
                            onTap: () => setState(() => _showPast = false),
                          ),
                          const SizedBox(width: 10),
                          AppFilterChip(
                            label: 'Past (${past.length})',
                            selected: _showPast,
                            onTap: () => setState(() => _showPast = true),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: list.isEmpty
                          ? EmptyState(
                              icon: Icons.task_alt_rounded,
                              title: _showPast
                                  ? 'No past assignments'
                                  : 'All caught up!',
                              message: _showPast
                                  ? 'Finished assignments will appear here.'
                                  : 'New assignments from your teachers will appear here.',
                            )
                          : ListView.builder(
                              padding: const EdgeInsets.fromLTRB(
                                18,
                                10,
                                18,
                                30,
                              ),
                              itemCount: list.length,
                              itemBuilder: (context, index) {
                                final a = list[index];
                                final status = _status(a.dueDate);

                                return AssignmentCard(
                                  title: a.title.isEmpty
                                      ? 'Assignment'
                                      : a.title,
                                  courseName: a.courseName,
                                  subtitleText: DateFormatter.shortDateWithTime(
                                    context,
                                    a.dueDate,
                                  ),
                                  trailing: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: status.$3,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      status.$1,
                                      style: TextStyle(
                                        color: status.$2,
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  onTap: () => _openAssignmentSubmission(a),
                                );
                              },
                            ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  void _openAssignmentSubmission(AssignmentModel assignment) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _AssignmentSubmissionSheet(assignment: assignment),
    );
  }
}

class _AssignmentSubmissionSheet extends StatefulWidget {
  final AssignmentModel assignment;
  const _AssignmentSubmissionSheet({required this.assignment});

  @override
  State<_AssignmentSubmissionSheet> createState() =>
      _AssignmentSubmissionSheetState();
}

class _AssignmentSubmissionSheetState
    extends State<_AssignmentSubmissionSheet> {
  final TextEditingController _commentCtrl = TextEditingController();
  PlatformFile? _pickedFile;
  bool _submitting = false;
  AssignmentSubmissionModel? _existingSubmission;

  @override
  void initState() {
    super.initState();
    final uid = AppDataStore.instance.currentUser?.id;
    if (uid != null) {
      _existingSubmission =
          AppDataStore.instance.getSubmission(widget.assignment.id, uid);
      _commentCtrl.text = _existingSubmission?.submissionText ?? '';
    }
  }

  @override
  void dispose() {
    _commentCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.any,
        withData: true,
      );
      if (result != null && result.files.isNotEmpty) {
        setState(() => _pickedFile = result.files.first);
      }
    } catch (e) {
      if (mounted) {
        UiHelper.showSnackBar(context, 'Could not select file: $e');
      }
    }
  }

  Future<void> _submit() async {
    final user = AppDataStore.instance.currentUser;
    if (user == null) return;

    final text = _commentCtrl.text.trim();
    if (text.isEmpty && _pickedFile == null && _existingSubmission == null) {
      UiHelper.showSnackBar(
        context,
        'Please write an answer or attach a file.',
      );
      return;
    }

    setState(() => _submitting = true);
    await Future<void>.delayed(const Duration(milliseconds: 150));

    final fileName = _pickedFile?.name ?? _existingSubmission?.fileName;
    AppDataStore.instance.submitAssignment(
      assignment: widget.assignment,
      student: user,
      submissionText: text,
      fileName: fileName,
    );

    if (!mounted) return;
    setState(() => _submitting = false);
    UiHelper.showSnackBar(
      context,
      'Assignment submitted successfully!',
      isSuccess: true,
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.assignment.title.isEmpty
        ? 'Assignment'
        : widget.assignment.title;
    final course = widget.assignment.courseName;
    final desc = widget.assignment.description;

    final isGraded = _existingSubmission?.marks != null;
    final marks = _existingSubmission?.marks;
    final feedback = _existingSubmission?.feedback ?? '';
    final existingFileName = _existingSubmission?.fileName;

    return Container(
      padding: EdgeInsets.fromLTRB(
        22,
        20,
        22,
        MediaQuery.of(context).viewInsets.bottom + 22,
      ),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 45,
                  height: 5,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              if (course.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  course,
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
              ],
              const SizedBox(height: 14),
              const Text(
                'Instructions',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
              const SizedBox(height: 6),
              Text(
                desc.isEmpty ? 'No specific instructions provided.' : desc,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 13.5,
                  height: 1.5,
                ),
              ),
              const Divider(height: 32),
              if (isGraded) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.successLight,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.success),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.verified_rounded,
                            color: AppColors.successDark,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Graded: $marks / 100',
                            style: const TextStyle(
                              color: AppColors.successText,
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                        ],
                      ),
                      if (feedback.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          'Feedback: $feedback',
                          style: const TextStyle(
                            color: AppColors.successText,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 18),
              ],
              Text(
                _existingSubmission != null
                    ? 'Your Submission'
                    : 'Submit Your Work',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              AppTextField(
                controller: _commentCtrl,
                maxLines: 4,
                hint: 'Type your solution, comments, or repository link...',
              ),
              const SizedBox(height: 12),
              if (_pickedFile != null)
                _filePreview(
                  name: _pickedFile!.name,
                  icon: Icons.file_present_rounded,
                  iconColor: AppColors.primary,
                  trailing: IconButton(
                    icon: const Icon(
                      Icons.close_rounded,
                      size: 18,
                      color: AppColors.error,
                    ),
                    onPressed: () => setState(() => _pickedFile = null),
                  ),
                )
              else if (existingFileName != null)
                _filePreview(
                  name: existingFileName,
                  icon: Icons.check_circle_rounded,
                  iconColor: AppColors.successDark,
                  trailing: TextButton(
                    onPressed: _pickFile,
                    child: const Text(
                      'Change',
                      style: TextStyle(fontSize: 12),
                    ),
                  ),
                )
              else
                OutlinedButton.icon(
                  onPressed: _pickFile,
                  icon: const Icon(Icons.upload_file_rounded, size: 18),
                  label: const Text('Attach File (Document, PDF, Image)'),
                ),
              const SizedBox(height: 20),
              AppButton(
                label: _existingSubmission != null
                    ? 'Update Submission'
                    : 'Turn In Assignment',
                height: 48,
                borderRadius: 14,
                isLoading: _submitting,
                onPressed: _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _filePreview({
    required String name,
    required IconData icon,
    required Color iconColor,
    required Widget trailing,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surfaceGrey,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, color: iconColor, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ),
          trailing,
        ],
      ),
    );
  }
}
