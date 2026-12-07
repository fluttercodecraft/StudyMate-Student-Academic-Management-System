import 'package:flutter/material.dart';
import 'package:study_mate/core/theme/app_colors.dart';
import 'package:study_mate/core/utils/date_formatter.dart';
import 'package:study_mate/core/utils/file_helper.dart';
import 'package:study_mate/core/utils/ui_helper.dart';
import 'package:study_mate/core/widgets/assignment_card.dart';
import 'package:study_mate/core/widgets/custom_app_bar.dart';
import 'package:study_mate/core/widgets/empty_state.dart';
import 'package:study_mate/data/dummy_data.dart';
import 'package:study_mate/features/teacher/screens/add_assignment_screen.dart';
import 'package:study_mate/models/assignment.dart';

class TeacherAssignmentsScreen extends StatelessWidget {
  const TeacherAssignmentsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = AppDataStore.instance;

    return Scaffold(
      backgroundColor: AppColors.teacherBackground,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const AddAssignmentScreen()),
        ),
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
            child: AnimatedBuilder(
              animation: store,
              builder: (context, _) {
                final user = store.currentUser;
                if (user == null) {
                  return const Center(child: Text('Please log in again.'));
                }

                final items = store.assignments
                    .where((a) => a.teacherId == user.id)
                    .toList()
                  ..sort((a, b) => b.dueDate.compareTo(a.dueDate));

                if (items.isEmpty) {
                  return const EmptyState(
                    icon: Icons.assignment_rounded,
                    title: 'No assignments yet',
                    message: 'Tap "New" to create your first assignment.',
                    accentColor: AppColors.secondary,
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 90),
                  itemCount: items.length,
                  itemBuilder: (context, i) {
                    final d = items[i];
                    final title = d.title.isEmpty ? 'Assignment' : d.title;
                    final isPast = d.dueDate.isBefore(DateTime.now());

                    return AssignmentCard(
                      title: title,
                      courseName: d.courseName,
                      subtitleText: [
                        '${isPast ? 'Was due' : 'Due'} ${DateFormatter.dateWithTime(context, d.dueDate)}',
                        'Tap to view submissions',
                      ].join('  •  '),
                      accentColor: AppColors.coral,
                      badgeBackgroundColor:
                          AppColors.coral.withValues(alpha: .12),
                      borderColor: AppColors.coral.withValues(alpha: .18),
                      onTap: () => _viewSubmissions(context, d),
                      trailing: IconButton(
                        onPressed: () => _confirmDelete(context, d.id, title),
                        icon: const Icon(
                          Icons.delete_outline_rounded,
                          color: AppColors.error,
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  void _viewSubmissions(BuildContext context, AssignmentModel assignment) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _SubmissionsSheet(assignment: assignment),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    String id,
    String title,
  ) async {
    final ok = await UiHelper.confirmDialog(
      context,
      title: 'Delete assignment?',
      message: '"$title" will be removed for all students.',
      confirmLabel: 'Delete',
      isDestructive: true,
    );
    if (ok) {
      AppDataStore.instance.deleteAssignment(id);
    }
  }
}

class _SubmissionsSheet extends StatelessWidget {
  final AssignmentModel assignment;

  const _SubmissionsSheet({required this.assignment});

  void _gradeSubmission(
    BuildContext context,
    AssignmentSubmissionModel sub,
    num marks,
    String feedback,
  ) {
    AppDataStore.instance.gradeSubmission(
      submissionId: sub.id,
      assignmentTitle: assignment.title,
      marks: marks,
      feedback: feedback,
    );
    UiHelper.showSnackBar(
      context,
      'Grade saved successfully!',
      isSuccess: true,
    );
  }

  void _showGradeDialog(
    BuildContext parentContext,
    AssignmentSubmissionModel sub,
  ) {
    final marksCtrl = TextEditingController(
      text: sub.marks?.toString() ?? '',
    );
    final feedbackCtrl = TextEditingController(
      text: sub.feedback ?? '',
    );

    showDialog(
      context: parentContext,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(
          'Grade: ${sub.studentName.isEmpty ? 'Student' : sub.studentName}',
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: marksCtrl,
              keyboardType: TextInputType.number,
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
              final m = num.tryParse(marksCtrl.text.trim()) ?? 0;
              Navigator.pop(ctx);
              _gradeSubmission(parentContext, sub, m, feedbackCtrl.text.trim());
            },
            child: const Text('Save Grade'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = AppDataStore.instance;
    final title = assignment.title.isEmpty ? 'Assignment' : assignment.title;

    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final submissions = store.submissionsForAssignment(assignment.id);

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
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            '${submissions.length} student submission${submissions.length == 1 ? '' : 's'}',
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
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
                child: submissions.isEmpty
                    ? const EmptyState(
                        icon: Icons.inbox_rounded,
                        title: 'No submissions yet',
                        message:
                            'Turned in assignments from students will appear here.',
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: submissions.length,
                        itemBuilder: (_, i) {
                          final sub = submissions[i];
                          final studentName = sub.studentName.isEmpty
                              ? 'Student'
                              : sub.studentName;
                          final text = sub.submissionText;
                          final fileName = sub.fileName ?? '';
                          final marks = sub.marks;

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
                                          FileHelper.firstInitial(
                                            studentName,
                                            fallback: 'S',
                                          ),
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
                                              studentName,
                                              style: const TextStyle(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 15,
                                              ),
                                            ),
                                            Text(
                                              DateFormatter.shortDate(
                                                sub.submittedAt,
                                              ),
                                              style: const TextStyle(
                                                color: AppColors.textSecondary,
                                                fontSize: 12,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      if (marks != null)
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 4,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppColors.successLight,
                                            borderRadius:
                                                BorderRadius.circular(10),
                                          ),
                                          child: Text(
                                            'Grade: $marks',
                                            style: const TextStyle(
                                              color: AppColors.successDark,
                                              fontWeight: FontWeight.bold,
                                              fontSize: 12,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                  if (text.isNotEmpty) ...[
                                    const SizedBox(height: 10),
                                    Text(
                                      text,
                                      style: const TextStyle(
                                        color: AppColors.textPrimary,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ],
                                  if (fileName.isNotEmpty) ...[
                                    const SizedBox(height: 10),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 6,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.surfaceGrey,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(
                                            Icons.attach_file,
                                            size: 16,
                                          ),
                                          const SizedBox(width: 6),
                                          Flexible(
                                            child: Text(
                                              fileName,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                  const SizedBox(height: 12),
                                  Align(
                                    alignment: Alignment.centerRight,
                                    child: OutlinedButton.icon(
                                      onPressed: () =>
                                          _showGradeDialog(context, sub),
                                      icon: const Icon(
                                        Icons.grade_rounded,
                                        size: 16,
                                      ),
                                      label: Text(
                                        marks == null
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
              ),
            ],
          ),
        );
      },
    );
  }
}
