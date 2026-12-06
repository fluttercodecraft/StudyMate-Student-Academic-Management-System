import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:open_filex/open_filex.dart';
import 'package:study_mate/core/services/supabase_auth_compat.dart';
import 'package:study_mate/core/services/supabase_database.dart';
import 'package:study_mate/core/services/supabase_service.dart';
import 'package:study_mate/core/services/supabase_storage.dart';
import 'package:study_mate/core/theme/app_colors.dart';
import 'package:study_mate/core/utils/date_formatter.dart';
import 'package:study_mate/core/utils/ui_helper.dart';
import 'package:study_mate/core/widgets/assignment_card.dart';
import 'package:study_mate/core/widgets/custom_app_bar.dart';
import 'package:study_mate/core/widgets/custom_button.dart';
import 'package:study_mate/core/widgets/custom_text_field.dart';
import 'package:study_mate/core/widgets/empty_state.dart';
import 'package:study_mate/services/notification_service.dart';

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

  int _byDueAsc(Map<String, dynamic> a, Map<String, dynamic> b) {
    final x = DateFormatter.parse(a['dueDate']);
    final y = DateFormatter.parse(b['dueDate']);
    if (x == null && y == null) return 0;
    if (x == null) return 1;
    if (y == null) return -1;
    return x.compareTo(y);
  }

  @override
  Widget build(BuildContext context) {
    final user = SupabaseAuthCompat.instance.currentUser;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          const AppGradientHeader(
            title: 'Assignments',
            icon: Icons.assignment_rounded,
          ),
          Expanded(
            child: user == null
                ? const EmptyState(
                    icon: Icons.lock_outline_rounded,
                    title: 'Please log in again',
                    message: 'Your session has expired.',
                  )
                : StreamBuilder<DatabaseEvent>(
                    stream:
                        SupabaseDatabase.instance.ref('assignments').onValue,
                    builder: (context, snap) {
                      if (snap.hasError) {
                        return EmptyState(
                          icon: Icons.error_outline_rounded,
                          title: 'Unable to load assignments',
                          message: '${snap.error}',
                        );
                      }
                      if (!snap.hasData) return const LoadingState();

                      final now = DateTime.now();
                      final raw = snap.data!.snapshot.value;
                      final all = <Map<String, dynamic>>[];

                      if (raw is Map) {
                        raw.forEach((k, v) {
                          if (v is Map) {
                            final item = Map<String, dynamic>.from(v);
                            item['assignmentId'] = item['assignmentId'] ?? k;
                            all.add(item);
                          }
                        });
                      }

                      final upcoming = all.where((a) {
                        final due = DateFormatter.parse(a['dueDate']);
                        return due == null || !due.isBefore(now);
                      }).toList()
                        ..sort(_byDueAsc);

                      final past = all.where((a) {
                        final due = DateFormatter.parse(a['dueDate']);
                        return due != null && due.isBefore(now);
                      }).toList()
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
                                      final due =
                                          DateFormatter.parse(a['dueDate']);
                                      final status = _status(due);

                                      return AssignmentCard(
                                        title: (a['title'] ?? 'Assignment')
                                            .toString(),
                                        courseName:
                                            (a['courseName'] ?? '').toString(),
                                        subtitleText: due == null
                                            ? ''
                                            : DateFormatter.shortDateWithTime(
                                                context,
                                                due,
                                              ),
                                        trailing: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 6,
                                          ),
                                          decoration: BoxDecoration(
                                            color: status.$3,
                                            borderRadius:
                                                BorderRadius.circular(10),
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
                                        onTap: () =>
                                            _openAssignmentSubmission(a),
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

  void _openAssignmentSubmission(Map<String, dynamic> assignment) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _AssignmentSubmissionSheet(assignment: assignment),
    );
  }
}

class _AssignmentSubmissionSheet extends StatefulWidget {
  final Map<String, dynamic> assignment;
  const _AssignmentSubmissionSheet({required this.assignment});

  @override
  State<_AssignmentSubmissionSheet> createState() =>
      _AssignmentSubmissionSheetState();
}

class _AssignmentSubmissionSheetState
    extends State<_AssignmentSubmissionSheet> {
  final TextEditingController _commentCtrl = TextEditingController();
  PlatformFile? _pickedFile;
  bool _loading = true;
  bool _submitting = false;
  Map<String, dynamic>? _existingSubmission;

  @override
  void initState() {
    super.initState();
    _loadSubmission();
  }

  @override
  void dispose() {
    _commentCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadSubmission() async {
    final uid = SupabaseAuthCompat.instance.currentUser?.uid;
    final aid = (widget.assignment['assignmentId'] ?? widget.assignment['id'])
        ?.toString();

    if (uid == null || aid == null) {
      if (mounted) setState(() => _loading = false);
      return;
    }

    try {
      final res = await SupabaseService.client
          .from('assignment_submissions')
          .select()
          .or('assignment_id.eq.$aid,assignmentId.eq.$aid')
          .or('student_id.eq.$uid,studentId.eq.$uid')
          .maybeSingle();

      if (res != null) {
        _existingSubmission = Map<String, dynamic>.from(res);
        _commentCtrl.text = (_existingSubmission!['submission_text'] ??
                _existingSubmission!['submissionText'] ??
                '')
            .toString();
      }
    } catch (e) {
      debugPrint('Error loading student submission: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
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
    final user = SupabaseAuthCompat.instance.currentUser;
    final aid = (widget.assignment['assignmentId'] ?? widget.assignment['id'])
        ?.toString();
    final teacherId = (widget.assignment['teacherId'] ??
            widget.assignment['teacher_id'] ??
            '')
        .toString();
    final assignmentTitle =
        (widget.assignment['title'] ?? 'Assignment').toString();

    if (user == null || aid == null) return;

    final text = _commentCtrl.text.trim();
    if (text.isEmpty && _pickedFile == null && _existingSubmission == null) {
      UiHelper.showSnackBar(
        context,
        'Please write an answer or attach a file.',
      );
      return;
    }

    setState(() => _submitting = true);

    try {
      String? fileUrl =
          _existingSubmission?['file_url'] ?? _existingSubmission?['fileUrl'];
      String? fileName = _existingSubmission?['file_name'] ??
          _existingSubmission?['fileName'];

      if (_pickedFile != null && _pickedFile!.bytes != null) {
        fileName = _pickedFile!.name;
        final storagePath =
            'submissions/$aid/${user.uid}_${DateTime.now().millisecondsSinceEpoch}_${_pickedFile!.name}';

        final storageRef = SupabaseStorageCompat.instance
            .ref('assignment-files')
            .child(storagePath);

        await storageRef.putData(_pickedFile!.bytes!);
        fileUrl = await storageRef.getDownloadURL();
      }

      final studentName = user.displayName?.isNotEmpty == true
          ? user.displayName!
          : (user.email?.split('@').first ?? 'Student');

      final submissionId = _existingSubmission?['id'] ??
          'sub_${DateTime.now().millisecondsSinceEpoch}_${user.uid.substring(0, 4)}';

      await SupabaseService.client.from('assignment_submissions').upsert({
        'id': submissionId,
        'assignment_id': aid,
        'assignmentId': aid,
        'student_id': user.uid,
        'studentId': user.uid,
        'student_name': studentName,
        'studentName': studentName,
        'submission_text': text,
        'submissionText': text,
        'file_url': fileUrl,
        'fileUrl': fileUrl,
        'file_name': fileName,
        'fileName': fileName,
        'submitted_at': DateTime.now().toIso8601String(),
        'submittedAt': DateTime.now().toIso8601String(),
      });

      if (teacherId.isNotEmpty) {
        await NotificationService.sendNotification(
          userId: teacherId,
          title: 'New Assignment Submission',
          message: '$studentName submitted assignment: $assignmentTitle',
          type: 'assignment',
          relatedId: aid,
        );
      }

      if (!mounted) return;
      UiHelper.showSnackBar(
        context,
        'Assignment submitted successfully!',
        isSuccess: true,
      );
      Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        UiHelper.showSnackBar(
          context,
          'Submission failed: $e',
          isSuccess: false,
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = (widget.assignment['title'] ?? 'Assignment').toString();
    final course = (widget.assignment['courseName'] ?? '').toString();
    final desc = (widget.assignment['description'] ?? '').toString();
    final teacherFile = (widget.assignment['fileUrl'] ??
            widget.assignment['file_url'] ??
            '')
        .toString();

    final isGraded =
        _existingSubmission != null && (_existingSubmission!['marks'] != null);
    final marks = _existingSubmission?['marks'];
    final feedback = (_existingSubmission?['feedback'] ?? '').toString();
    final existingFileName = (_existingSubmission?['file_name'] ??
            _existingSubmission?['fileName'])
        ?.toString();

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
              if (teacherFile.isNotEmpty) ...[
                const SizedBox(height: 10),
                InkWell(
                  onTap: () => OpenFilex.open(teacherFile),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primarySurface,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.attachment_rounded,
                          size: 16,
                          color: AppColors.primary,
                        ),
                        SizedBox(width: 6),
                        Text(
                          'Teacher Attachment',
                          style: TextStyle(
                            color: AppColors.primary,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              const Divider(height: 32),
              if (_loading)
                const Padding(
                  padding: EdgeInsets.all(20),
                  child: LoadingState(),
                )
              else ...[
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
