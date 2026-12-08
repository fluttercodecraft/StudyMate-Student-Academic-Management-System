import 'package:flutter/material.dart';
import 'package:study_mate/Services/assignment_service.dart';
import 'package:study_mate/Services/notification_service.dart';
import 'package:study_mate/core/services/supabase_service.dart';
import 'package:study_mate/core/theme/app_colors.dart';
import 'package:study_mate/core/utils/date_formatter.dart';
import 'package:study_mate/core/utils/file_helper.dart';
import 'package:study_mate/core/utils/ui_helper.dart';
import 'package:study_mate/core/widgets/assignment_card.dart';
import 'package:study_mate/core/widgets/custom_app_bar.dart';
import 'package:study_mate/core/widgets/empty_state.dart';
import 'package:study_mate/features/teacher/screens/add_assignment_screen.dart';
import 'package:study_mate/models/assignment.dart';

class TeacherAssignmentsScreen extends StatefulWidget {
  const TeacherAssignmentsScreen({super.key});

  @override
  State<TeacherAssignmentsScreen> createState() =>
      _TeacherAssignmentsScreenState();
}

class _TeacherAssignmentsScreenState extends State<TeacherAssignmentsScreen> {
  final AssignmentService _service = AssignmentService();
  late Future<List<AssignmentModel>> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<List<AssignmentModel>> _load() {
    final uid = SupabaseService.currentUserId;
    if (uid == null) return Future.value([]);
    return _service.getTeacherAssignments(uid);
  }

  Future<void> _refresh() async {
    setState(() => _future = _load());
    await _future;
  }

  Future<void> _viewSubmissions(AssignmentModel assignment) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _SubmissionsSheet(assignment: assignment),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    AssignmentModel assignment,
  ) async {
    final ok = await UiHelper.confirmDialog(
      context,
      title: 'Delete assignment?',
      message: '"${assignment.title}" will be removed for all students.',
      confirmLabel: 'Delete',
      isDestructive: true,
    );
    if (!ok || !mounted) return;

    try {
      await _service.deleteAssignment(assignment.id);
      if (!mounted) return;
      UiHelper.showSnackBar(
        context,
        'Assignment deleted successfully.',
        isSuccess: true,
      );
      await _refresh();
    } catch (error) {
      if (mounted) {
        UiHelper.showSnackBar(
          context,
          'Could not delete assignment: $error',
          isSuccess: false,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.teacherBackground,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final created = await Navigator.push<bool>(
            context,
            MaterialPageRoute(builder: (_) => const AddAssignmentScreen()),
          );
          if (created == true && mounted) await _refresh();
        },
        backgroundColor: AppColors.coral,
        foregroundColor: AppColors.surface,
        icon: const Icon(Icons.add_rounded),
        label: const Text('New', style: TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: Column(
        children: [
          const AppGradientHeader(
            title: 'My Assignments',
            gradientColors: AppGradientHeader.teacherGradient,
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
                    accentColor: AppColors.secondary,
                  );
                }

                final items = snapshot.data ?? const <AssignmentModel>[];
                if (items.isEmpty) {
                  return const EmptyState(
                    icon: Icons.assignment_rounded,
                    title: 'No assignments yet',
                    message: 'Tap "New" to create your first assignment.',
                    accentColor: AppColors.secondary,
                  );
                }

                return RefreshIndicator(
                  onRefresh: _refresh,
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 90),
                    itemCount: items.length,
                    itemBuilder: (context, index) {
                      final assignment = items[index];
                      final title = assignment.title.isEmpty
                          ? 'Assignment'
                          : assignment.title;
                      final isPast =
                          assignment.dueDate.isBefore(DateTime.now());
                      return AssignmentCard(
                        title: title,
                        courseName: assignment.courseName,
                        subtitleText: [
                          '${isPast ? 'Was due' : 'Due'} ${DateFormatter.dateWithTime(context, assignment.dueDate)}',
                          'Tap to view submissions',
                        ].join('  •  '),
                        accentColor: AppColors.coral,
                        badgeBackgroundColor:
                            AppColors.coral.withValues(alpha: .12),
                        borderColor: AppColors.coral.withValues(alpha: .18),
                        onTap: () => _viewSubmissions(assignment),
                        trailing: IconButton(
                          onPressed: () =>
                              _confirmDelete(context, assignment),
                          icon: const Icon(
                            Icons.delete_outline_rounded,
                            color: AppColors.error,
                          ),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _SubmissionsSheet extends StatefulWidget {
  final AssignmentModel assignment;

  const _SubmissionsSheet({required this.assignment});

  @override
  State<_SubmissionsSheet> createState() => _SubmissionsSheetState();
}

class _SubmissionsSheetState extends State<_SubmissionsSheet> {
  final AssignmentService _service = AssignmentService();
  late Future<List<AssignmentSubmissionModel>> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<List<AssignmentSubmissionModel>> _load() {
    return _service.getTeacherSubmissions(widget.assignment.id);
  }

  Future<void> _refresh() async {
    setState(() => _future = _load());
    await _future;
  }

  Future<void> _showGradeDialog(AssignmentSubmissionModel submission) async {
    final marksCtrl = TextEditingController(
      text: submission.marks?.toString() ?? '',
    );
    final feedbackCtrl = TextEditingController(
      text: submission.feedback ?? '',
    );

    final result = await showDialog<(num, String)>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(
          'Grade: ${submission.studentName.isEmpty ? 'Student' : submission.studentName}',
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: marksCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Marks obtained'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: feedbackCtrl,
              maxLines: 2,
              decoration: const InputDecoration(labelText: 'Feedback / Remarks'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              final marks = num.tryParse(marksCtrl.text.trim());
              if (marks == null || marks < 0) return;
              Navigator.pop(ctx, (marks, feedbackCtrl.text.trim()));
            },
            child: const Text('Save Grade'),
          ),
        ],
      ),
    );
    marksCtrl.dispose();
    feedbackCtrl.dispose();
    if (result == null || !mounted) return;

    try {
      await _service.gradeSubmission(
        submissionId: submission.id,
        marks: result.$1,
        feedback: result.$2,
      );
      await NotificationService.sendNotification(
        userId: submission.studentId,
        title: 'Assignment graded: ${widget.assignment.title}',
        message: 'Your assignment received ${result.$1} marks.',
        type: 'assignment',
        relatedId: widget.assignment.id,
      );
      if (!mounted) return;
      UiHelper.showSnackBar(
        context,
        'Grade saved successfully!',
        isSuccess: true,
      );
      await _refresh();
    } catch (error) {
      if (mounted) {
        UiHelper.showSnackBar(
          context,
          'Could not save grade: $error',
          isSuccess: false,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final title =
        widget.assignment.title.isEmpty ? 'Assignment' : widget.assignment.title;
    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          Container(
            margin: const EdgeInsets.symmetric(vertical: 10),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.border,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 14),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: FutureBuilder<List<AssignmentSubmissionModel>>(
              future: _future,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return EmptyState(
                    icon: Icons.cloud_off_rounded,
                    title: 'Could not load submissions',
                    message: snapshot.error.toString(),
                    actionLabel: 'Retry',
                    onAction: _refresh,
                  );
                }
                final submissions =
                    snapshot.data ?? const <AssignmentSubmissionModel>[];
                if (submissions.isEmpty) {
                  return const EmptyState(
                    icon: Icons.inbox_rounded,
                    title: 'No submissions yet',
                    message:
                        'Turned in assignments from students will appear here.',
                  );
                }

                return RefreshIndicator(
                  onRefresh: _refresh,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: submissions.length,
                    itemBuilder: (context, index) {
                      final submission = submissions[index];
                      final name = submission.studentName.isEmpty
                          ? 'Student'
                          : submission.studentName;
                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  CircleAvatar(
                                    backgroundColor: AppColors.primaryLight,
                                    child: Text(
                                      FileHelper.firstInitial(name, fallback: 'S'),
                                      style: const TextStyle(
                                        color: AppColors.primary,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          name,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 15,
                                          ),
                                        ),
                                        Text(
                                          DateFormatter.shortDate(
                                            submission.submittedAt,
                                          ),
                                          style: const TextStyle(
                                            color: AppColors.textSecondary,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (submission.marks != null)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.successLight,
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Text(
                                        'Grade: ${submission.marks}',
                                        style: const TextStyle(
                                          color: AppColors.successDark,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                              if (submission.submissionText.isNotEmpty) ...[
                                const SizedBox(height: 10),
                                Text(
                                  submission.submissionText,
                                  style: const TextStyle(
                                    color: AppColors.textPrimary,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                              if (submission.fileName?.isNotEmpty == true) ...[
                                const SizedBox(height: 10),
                                Row(
                                  children: [
                                    const Icon(Icons.attach_file, size: 16),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Text(
                                        submission.fileName!,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                              const SizedBox(height: 12),
                              Align(
                                alignment: Alignment.centerRight,
                                child: OutlinedButton.icon(
                                  onPressed: () =>
                                      _showGradeDialog(submission),
                                  icon: const Icon(
                                    Icons.grade_rounded,
                                    size: 16,
                                  ),
                                  label: Text(
                                    submission.marks == null
                                        ? 'Assign Grade'
                                        : 'Update Grade',
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
