import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:study_mate/Services/assignment_service.dart';
import 'package:study_mate/core/services/supabase_service.dart';
import 'package:study_mate/core/theme/app_colors.dart';
import 'package:study_mate/core/utils/date_formatter.dart';
import 'package:study_mate/core/utils/ui_helper.dart';
import 'package:study_mate/core/widgets/assignment_card.dart';
import 'package:study_mate/core/widgets/custom_app_bar.dart';
import 'package:study_mate/core/widgets/custom_button.dart';
import 'package:study_mate/core/widgets/custom_text_field.dart';
import 'package:study_mate/core/widgets/empty_state.dart';
import 'package:study_mate/models/assignment.dart';

class AssignmentsScreen extends StatefulWidget {
  const AssignmentsScreen({super.key});

  @override
  State<AssignmentsScreen> createState() => _AssignmentsScreenState();
}

class _AssignmentsScreenState extends State<AssignmentsScreen> {
  final AssignmentService _service = AssignmentService();
  bool _showPast = false;
  late Future<List<AssignmentModel>> _future;

  @override
  void initState() {
    super.initState();
    _future = _service.getStudentAssignments();
  }

  Future<void> _refresh() async {
    setState(() => _future = _service.getStudentAssignments());
    await _future;
  }

  (String, Color, Color) _status(DateTime due) {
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          const AppGradientHeader(
            title: 'Assignments',
            icon: Icons.assignment_rounded,
          ),
          Expanded(
            child: FutureBuilder<List<AssignmentModel>>(
              future: _future,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return EmptyState(
                    icon: Icons.cloud_off_rounded,
                    title: 'Could not load assignments',
                    message: snapshot.error.toString(),
                    actionLabel: 'Retry',
                    onAction: _refresh,
                  );
                }

                final all = snapshot.data ?? const <AssignmentModel>[];
                final now = DateTime.now();
                final upcoming = all
                    .where((a) => !a.dueDate.isBefore(now))
                    .toList()
                  ..sort((a, b) => a.dueDate.compareTo(b.dueDate));
                final past = all.where((a) => a.dueDate.isBefore(now)).toList()
                  ..sort((a, b) => b.dueDate.compareTo(a.dueDate));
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
                          : RefreshIndicator(
                              onRefresh: _refresh,
                              child: ListView.builder(
                                physics: const AlwaysScrollableScrollPhysics(),
                                padding: const EdgeInsets.fromLTRB(
                                  18,
                                  10,
                                  18,
                                  30,
                                ),
                                itemCount: list.length,
                                itemBuilder: (context, index) {
                                  final assignment = list[index];
                                  final status = _status(assignment.dueDate);
                                  return AssignmentCard(
                                    title: assignment.title.isEmpty
                                        ? 'Assignment'
                                        : assignment.title,
                                    courseName: assignment.courseName,
                                    subtitleText:
                                        DateFormatter.shortDateWithTime(
                                      context,
                                      assignment.dueDate,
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
                                    onTap: () async {
                                      final changed = await showModalBottomSheet<bool>(
                                        context: context,
                                        isScrollControlled: true,
                                        backgroundColor: Colors.transparent,
                                        builder: (_) => _AssignmentSubmissionSheet(
                                          assignment: assignment,
                                        ),
                                      );
                                      if (changed == true && mounted) {
                                        await _refresh();
                                      }
                                    },
                                  );
                                },
                              ),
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
  final AssignmentService _service = AssignmentService();
  final TextEditingController _commentCtrl = TextEditingController();
  PlatformFile? _pickedFile;
  bool _submitting = false;
  bool _loading = true;
  AssignmentSubmissionModel? _existingSubmission;

  String? get _studentId => SupabaseService.currentUserId;
  String get _studentName => SupabaseService.client.auth.currentUser
          ?.userMetadata?['name']
          ?.toString() ??
      'Student';

  @override
  void initState() {
    super.initState();
    _loadExisting();
  }

  Future<void> _loadExisting() async {
    final uid = _studentId;
    if (uid == null) {
      setState(() => _loading = false);
      return;
    }
    try {
      final result = await _service.getStudentSubmission(
        assignmentId: widget.assignment.id,
        studentId: uid,
      );
      if (!mounted) return;
      setState(() {
        _existingSubmission = result;
        _commentCtrl.text = result?.submissionText ?? '';
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _loading = false);
      UiHelper.showSnackBar(context, 'Could not load your submission: $error');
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
    } catch (error) {
      if (mounted) {
        UiHelper.showSnackBar(context, 'Could not select file: $error');
      }
    }
  }

  Future<void> _submit() async {
    final uid = _studentId;
    if (uid == null) {
      UiHelper.showSnackBar(context, 'Please log in again.');
      return;
    }
    if (_existingSubmission?.marks != null) {
      UiHelper.showSnackBar(
        context,
        'This submission has already been graded and can no longer be changed.',
      );
      return;
    }

    final text = _commentCtrl.text.trim();
    if (text.isEmpty && _pickedFile == null &&
        _existingSubmission?.fileName == null) {
      UiHelper.showSnackBar(
        context,
        'Please write an answer or attach a file.',
      );
      return;
    }

    setState(() => _submitting = true);
    try {
      await _service.submitStudentWork(
        assignment: widget.assignment,
        studentId: uid,
        studentName: _studentName,
        submissionText: text,
        file: _pickedFile,
        existingFileName: _existingSubmission?.fileName,
        existingFilePath: _existingSubmission?.filePath,
      );

      if (!mounted) return;
      UiHelper.showSnackBar(
        context,
        'Assignment submitted successfully!',
        isSuccess: true,
      );
      Navigator.pop(context, true);
    } catch (error) {
      if (mounted) {
        UiHelper.showSnackBar(
          context,
          'Could not submit assignment: $error',
          isSuccess: false,
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final assignment = widget.assignment;
    final title = assignment.title.isEmpty ? 'Assignment' : assignment.title;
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
        child: _loading
            ? const Padding(
                padding: EdgeInsets.all(40),
                child: Center(child: CircularProgressIndicator()),
              )
            : SingleChildScrollView(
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
                    const SizedBox(height: 4),
                    Text(
                      assignment.courseName,
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Instructions',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      assignment.description.isEmpty
                          ? 'No specific instructions provided.'
                          : assignment.description,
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
                                  'Graded: $marks',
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
                    if (isGraded)
                      Text(
                        _existingSubmission!.submissionText,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 13,
                        ),
                      )
                    else
                      AppTextField(
                        controller: _commentCtrl,
                        maxLines: 4,
                        hint: 'Type your solution, comments, or repository link...',
                      ),
                    const SizedBox(height: 12),
                    if (_pickedFile != null)
                      _filePreview(
                        name: _pickedFile!.name,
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
                        trailing: isGraded
                            ? const Icon(Icons.lock_rounded, size: 18)
                            : TextButton(
                                onPressed: _pickFile,
                                child: const Text('Change'),
                              ),
                      )
                    else if (!isGraded)
                      OutlinedButton.icon(
                        onPressed: _pickFile,
                        icon: const Icon(Icons.upload_file_rounded, size: 18),
                        label: const Text('Attach File (Document, PDF, Image)'),
                      ),
                    if (!isGraded) ...[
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
                  ],
                ),
              ),
      ),
    );
  }

  Widget _filePreview({
    required String name,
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
          const Icon(
            Icons.file_present_rounded,
            color: AppColors.primary,
            size: 22,
          ),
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
