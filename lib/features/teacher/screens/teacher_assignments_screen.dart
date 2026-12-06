import 'package:flutter/material.dart';
import 'package:study_mate/core/services/supabase_auth_compat.dart';
import 'package:study_mate/core/services/supabase_database.dart';
import 'package:study_mate/core/services/supabase_service.dart';
import 'package:study_mate/core/theme/app_colors.dart';
import 'package:study_mate/core/utils/date_formatter.dart';
import 'package:study_mate/core/utils/file_helper.dart';
import 'package:study_mate/core/utils/ui_helper.dart';
import 'package:study_mate/core/widgets/assignment_card.dart';
import 'package:study_mate/core/widgets/custom_app_bar.dart';
import 'package:study_mate/core/widgets/empty_state.dart';
import 'package:study_mate/features/teacher/screens/add_assignment_screen.dart';
import 'package:study_mate/services/notification_service.dart';

class TeacherAssignmentsScreen extends StatelessWidget {
  const TeacherAssignmentsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = SupabaseAuthCompat.instance.currentUser;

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
            child: user == null
                ? const Center(child: Text('Please log in again.'))
                : StreamBuilder<DatabaseEvent>(
                    stream:
                        SupabaseDatabase.instance.ref('assignments').onValue,
                    builder: (context, snap) {
                      if (snap.hasError) {
                        return EmptyState(
                          icon: Icons.error_outline_rounded,
                          title: 'Unable to load',
                          message: '${snap.error}',
                          accentColor: AppColors.secondary,
                        );
                      }
                      if (!snap.hasData) {
                        return const LoadingState(color: AppColors.secondary);
                      }

                      final raw = snap.data!.snapshot.value;
                      final items = <Map<String, dynamic>>[];

                      if (raw is Map) {
                        raw.forEach((key, value) {
                          if (value is Map) {
                            final a = Map<String, dynamic>.from(value);
                            if (a['teacherId']?.toString() == user.uid) {
                              a['assignmentId'] = a['assignmentId'] ?? key;
                              items.add(a);
                            }
                          }
                        });
                      }

                      items.sort((a, b) {
                        final x = DateFormatter.parse(a['dueDate']);
                        final y = DateFormatter.parse(b['dueDate']);
                        if (x == null || y == null) return 0;
                        return y.compareTo(x);
                      });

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
                          final id = d['assignmentId'].toString();
                          final title = (d['title'] ?? 'Assignment').toString();
                          final course = (d['courseName'] ?? '').toString();
                          final due = DateFormatter.parse(d['dueDate']);
                          final isPast =
                              due != null && due.isBefore(DateTime.now());

                          return AssignmentCard(
                            title: title,
                            courseName: course,
                            subtitleText: [
                              if (due != null)
                                '${isPast ? 'Was due' : 'Due'} ${DateFormatter.dateWithTime(context, due)}'
                              else
                                'No due date',
                              'Tap to view submissions',
                            ].join('  •  '),
                            accentColor: AppColors.coral,
                            badgeBackgroundColor:
                                AppColors.coral.withValues(alpha: .12),
                            borderColor: AppColors.coral.withValues(alpha: .18),
                            onTap: () => _viewSubmissions(context, d),
                            trailing: IconButton(
                              onPressed: () =>
                                  _confirmDelete(context, id, title),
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

  void _viewSubmissions(
    BuildContext context,
    Map<String, dynamic> assignment,
  ) {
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
      await SupabaseDatabase.instance.ref('assignments/$id').remove();
    }
  }
}

class _SubmissionsSheet extends StatefulWidget {
  final Map<String, dynamic> assignment;

  const _SubmissionsSheet({required this.assignment});

  @override
  State<_SubmissionsSheet> createState() => _SubmissionsSheetState();
}

class _SubmissionsSheetState extends State<_SubmissionsSheet> {
  bool _loading = true;
  List<Map<String, dynamic>> _submissions = [];

  @override
  void initState() {
    super.initState();
    _loadSubmissions();
  }

  Future<void> _loadSubmissions() async {
    final aid = (widget.assignment['assignmentId'] ?? widget.assignment['id'])
        ?.toString();
    if (aid == null) return;

    try {
      final rows = await SupabaseService.client
          .from('assignment_submissions')
          .select()
          .or('assignment_id.eq.$aid,assignmentId.eq.$aid');

      if (mounted) {
        setState(() {
          _submissions = List<Map<String, dynamic>>.from(rows);
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _gradeSubmission(
    Map<String, dynamic> sub,
    num marks,
    String feedback,
  ) async {
    final subId = sub['id']?.toString();
    if (subId == null) return;

    try {
      await SupabaseService.client
          .from('assignment_submissions')
          .update({'marks': marks, 'feedback': feedback}).eq('id', subId);

      final studentId = (sub['student_id'] ?? sub['studentId'])?.toString();
      if (studentId != null) {
        await NotificationService.sendNotification(
          userId: studentId,
          title: 'Assignment Graded',
          message:
              'Your submission for ${widget.assignment['title']} has been graded: $marks marks.',
          type: 'mark',
          relatedId: subId,
        );
      }

      _loadSubmissions();
      if (mounted) {
        UiHelper.showSnackBar(
          context,
          'Grade saved successfully!',
          isSuccess: true,
        );
      }
    } catch (e) {
      if (mounted) {
        UiHelper.showSnackBar(
          context,
          'Failed to save grade: $e',
          isSuccess: false,
        );
      }
    }
  }

  void _showGradeDialog(Map<String, dynamic> sub) {
    final marksCtrl = TextEditingController(
      text: sub['marks']?.toString() ?? '',
    );
    final feedbackCtrl = TextEditingController(
      text: sub['feedback']?.toString() ?? '',
    );

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(
          'Grade: ${sub['student_name'] ?? sub['studentName'] ?? 'Student'}',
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
              _gradeSubmission(sub, m, feedbackCtrl.text.trim());
            },
            child: const Text('Save Grade'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final title = (widget.assignment['title'] ?? 'Assignment').toString();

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
                        '${_submissions.length} student submission${_submissions.length == 1 ? '' : 's'}',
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
            child: _loading
                ? const LoadingState()
                : _submissions.isEmpty
                    ? const EmptyState(
                        icon: Icons.inbox_rounded,
                        title: 'No submissions yet',
                        message:
                            'Turned in assignments from students will appear here.',
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: _submissions.length,
                        itemBuilder: (_, i) {
                          final sub = _submissions[i];
                          final studentName = (sub['student_name'] ??
                                  sub['studentName'] ??
                                  'Student')
                              .toString();
                          final text = (sub['submission_text'] ??
                                  sub['submissionText'] ??
                                  '')
                              .toString();
                          final fileName =
                              (sub['file_name'] ?? sub['fileName'] ?? '')
                                  .toString();
                          final marks = sub['marks'];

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
                                            if (sub['submitted_at'] != null ||
                                                sub['submittedAt'] != null)
                                              Text(
                                                (sub['submitted_at'] ??
                                                        sub['submittedAt'])
                                                    .toString()
                                                    .split('T')
                                                    .first,
                                                style: const TextStyle(
                                                  color:
                                                      AppColors.textSecondary,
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
                                      onPressed: () => _showGradeDialog(sub),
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
  }
}
