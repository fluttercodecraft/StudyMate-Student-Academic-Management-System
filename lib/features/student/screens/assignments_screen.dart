import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:open_filex/open_filex.dart';
import 'package:study_mate/core/services/supabase_database.dart';
import 'package:study_mate/core/services/supabase_auth_compat.dart';
import 'package:study_mate/core/services/supabase_service.dart';
import 'package:study_mate/core/services/supabase_storage.dart';
import 'package:study_mate/services/notification_service.dart';
import 'package:study_mate/core/theme/app_colors.dart';

class AssignmentsScreen extends StatefulWidget {
  const AssignmentsScreen({super.key});

  @override
  State<AssignmentsScreen> createState() => _AssignmentsScreenState();
}

class _AssignmentsScreenState extends State<AssignmentsScreen> {
  static const Color primary = AppColors.primary;
  static const Color primaryDark = AppColors.primaryDark;
  static const Color background = AppColors.background;
  static const Color textDark = AppColors.textPrimary;
  static const Color textGrey = AppColors.textSecondary;
  static const Color amber = AppColors.warning;
  static const Color amberBg = AppColors.warningLight;
  static const Color green = AppColors.successDark;
  static const Color greenBg = AppColors.successLight;

  bool _showPast = false;

  BoxDecoration _card() => BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(18),
    boxShadow: const [
      BoxShadow(
        color: AppColors.cardShadow,
        blurRadius: 14,
        offset: Offset(0, 5),
      ),
    ],
  );

  DateTime? _toDate(dynamic v) {
    if (v is int) return DateTime.fromMillisecondsSinceEpoch(v);
    if (v is String) return DateTime.tryParse(v);
    return null;
  }

  String _formatDue(DateTime d) {
    const m = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    final t = TimeOfDay.fromDateTime(d).format(context);
    return '${d.day} ${m[d.month - 1]}, $t';
  }

  (String, Color, Color) _status(DateTime? due) {
    if (due == null) return ('No due date', textGrey, AppColors.surfaceGrey);
    final now = DateTime.now();
    if (due.isBefore(now)) {
      return ('Overdue', AppColors.errorDark, AppColors.errorLight);
    }
    final days = DateTime(due.year, due.month, due.day)
        .difference(DateTime(now.year, now.month, now.day))
        .inDays;
    if (days == 0) {
      return ('Due today', AppColors.warningDark, amberBg);
    }
    if (days == 1) {
      return ('Tomorrow', AppColors.warningDark, amberBg);
    }
    return ('$days days left', green, greenBg);
  }

  @override
  Widget build(BuildContext context) {
    final user = SupabaseAuthCompat.instance.currentUser;

    return Scaffold(
      backgroundColor: background,
      body: Column(
        children: [
          _header(context),
          Expanded(
            child: user == null
                ? _stateView(Icons.lock_outline_rounded, 'Please log in again',
                'Your session has expired.')
                : StreamBuilder<DatabaseEvent>(
              stream: SupabaseDatabase.instance.ref('assignments').onValue,
              builder: (context, snap) {
                if (snap.hasError) {
                  return _stateView(Icons.error_outline_rounded,
                      'Unable to load assignments', '${snap.error}');
                }
                if (!snap.hasData) {
                  return const Center(
                    child: CircularProgressIndicator(color: primary),
                  );
                }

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
                  final due = _toDate(a['dueDate']);
                  return due == null || !due.isBefore(now);
                }).toList()
                  ..sort(_byDueAsc);

                final past = all.where((a) {
                  final due = _toDate(a['dueDate']);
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
                          _chip('Upcoming (${upcoming.length})',
                              !_showPast, () {
                                setState(() => _showPast = false);
                              }),
                          const SizedBox(width: 10),
                          _chip('Past (${past.length})', _showPast, () {
                            setState(() => _showPast = true);
                          }),
                        ],
                      ),
                    ),
                    Expanded(
                      child: list.isEmpty
                          ? _stateView(
                        Icons.task_alt_rounded,
                        _showPast
                            ? 'No past assignments'
                            : 'All caught up!',
                        _showPast
                            ? 'Finished assignments will appear here.'
                            : 'New assignments from your teachers will appear here.',
                      )
                          : ListView(
                        padding: const EdgeInsets.fromLTRB(
                            18, 10, 18, 30),
                        children: list.map(_assignmentCard).toList(),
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

  int _byDueAsc(Map<String, dynamic> a, Map<String, dynamic> b) {
    final x = _toDate(a['dueDate']);
    final y = _toDate(b['dueDate']);
    if (x == null && y == null) return 0;
    if (x == null) return 1;
    if (y == null) return -1;
    return x.compareTo(y);
  }

  Widget _header(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
          12, MediaQuery.of(context).padding.top + 8, 18, 24),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [primary, primaryDark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(30)),
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.arrow_back_ios_new_rounded,
                color: Colors.white, size: 20),
          ),
          const Expanded(
            child: Text(
              'Assignments',
              style: TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: Colors.white24,
              borderRadius: BorderRadius.circular(13),
            ),
            child: const Icon(Icons.assignment_rounded,
                color: Colors.white, size: 22),
          ),
        ],
      ),
    );
  }

  Widget _chip(String label, bool selected, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
        decoration: BoxDecoration(
          color: selected ? primary : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? primary : AppColors.borderLight,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : textGrey,
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  Widget _assignmentCard(Map<String, dynamic> a) {
    final title = (a['title'] ?? 'Assignment').toString();
    final course = (a['courseName'] ?? '').toString();
    final due = _toDate(a['dueDate']);
    final status = _status(due);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        decoration: _card(),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: () => _openAssignmentSubmission(a),
            child: Padding(
              padding: const EdgeInsets.all(15),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: amberBg,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(Icons.assignment_rounded,
                        color: amber, size: 24),
                  ),
                  const SizedBox(width: 13),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14.5,
                            color: textDark,
                          ),
                        ),
                        if (course.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 3),
                            child: Text(
                              course,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  color: textGrey, fontSize: 12),
                            ),
                          ),
                        if (due != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Row(
                              children: [
                                const Icon(Icons.schedule_rounded,
                                    size: 14, color: textGrey),
                                const SizedBox(width: 4),
                                Text(
                                  _formatDue(due),
                                  style: const TextStyle(
                                      color: textGrey, fontSize: 11.5),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 6),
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
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _openAssignmentSubmission(Map<String, dynamic> assignment) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _AssignmentSubmissionSheet(assignment: assignment),
    );
  }

  Widget _stateView(IconData icon, String title, String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 85,
              height: 85,
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(25),
              ),
              child: Icon(icon, color: primary, size: 42),
            ),
            const SizedBox(height: 20),
            Text(title,
                style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                    color: textDark)),
            const SizedBox(height: 8),
            Text(message,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    color: textGrey, fontSize: 13, height: 1.5)),
          ],
        ),
      ),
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
  static const Color primary = AppColors.primary;
  static const Color textDark = AppColors.textPrimary;
  static const Color textGrey = AppColors.textSecondary;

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
        setState(() {
          _pickedFile = result.files.first;
        });
      }
    } catch (e) {
      debugPrint('File picker error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not select file: $e')),
        );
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
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please write an answer or attach a file.')),
      );
      return;
    }

    setState(() => _submitting = true);

    try {
      String? fileUrl = _existingSubmission?['file_url'] ??
          _existingSubmission?['fileUrl'];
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

      final submissionData = {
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
      };

      await SupabaseService.client
          .from('assignment_submissions')
          .upsert(submissionData);

      // Notify the teacher about submission
      if (teacherId.isNotEmpty) {
        await NotificationService.sendNotification(
          userId: teacherId,
          title: 'New Assignment Submission',
          message: '$studentName submitted assignment: $assignmentTitle',
          type: 'assignment',
          relatedId: aid,
        );
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: AppColors.successDark,
            content: Text('Assignment submitted successfully!'),
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      debugPrint('Error submitting assignment: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: Colors.red,
            content: Text('Submission failed: $e'),
          ),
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

    final isGraded = _existingSubmission != null &&
        (_existingSubmission!['marks'] != null);
    final marks = _existingSubmission?['marks'];
    final feedback = (_existingSubmission?['feedback'] ?? '').toString();

    return Container(
      padding: EdgeInsets.fromLTRB(
          22, 20, 22, MediaQuery.of(context).viewInsets.bottom + 22),
      decoration: const BoxDecoration(
        color: Colors.white,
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
                    color: Colors.grey.shade300,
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
                  color: textDark,
                ),
              ),
              if (course.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  course,
                  style: const TextStyle(
                    color: primary,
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
                    color: textGrey, fontSize: 13.5, height: 1.5),
              ),
              if (teacherFile.isNotEmpty) ...[
                const SizedBox(height: 10),
                InkWell(
                  onTap: () => OpenFilex.open(teacherFile),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: AppColors.primarySurface,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.attachment_rounded,
                            size: 16, color: primary),
                        SizedBox(width: 6),
                        Text(
                          'Teacher Attachment',
                          style: TextStyle(
                            color: primary,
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
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(20),
                    child: CircularProgressIndicator(color: primary),
                  ),
                )
              else ...[
                // Grade card if graded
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
                            const Icon(Icons.verified_rounded,
                                color: AppColors.successDark, size: 20),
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
                                color: AppColors.successText, fontSize: 13),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                ],

                // Submission form
                Text(
                  _existingSubmission != null
                      ? 'Your Submission'
                      : 'Submit Your Work',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: textDark,
                  ),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _commentCtrl,
                  maxLines: 4,
                  decoration: InputDecoration(
                    hintText:
                        'Type your solution, comments, or repository link...',
                    hintStyle:
                        const TextStyle(color: textGrey, fontSize: 13),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // Selected or existing file preview
                if (_pickedFile != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceGrey,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.file_present_rounded,
                            color: primary, size: 22),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            _pickedFile!.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontWeight: FontWeight.w600, fontSize: 13),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close_rounded,
                              size: 18, color: Colors.red),
                          onPressed: () =>
                              setState(() => _pickedFile = null),
                        ),
                      ],
                    ),
                  )
                else if (_existingSubmission?['file_name'] != null ||
                    _existingSubmission?['fileName'] != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceGrey,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.check_circle_rounded,
                            color: AppColors.successDark, size: 20),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            (_existingSubmission?['file_name'] ??
                                    _existingSubmission?['fileName'])
                                .toString(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontWeight: FontWeight.w600, fontSize: 13),
                          ),
                        ),
                        TextButton(
                          onPressed: _pickFile,
                          child: const Text('Change',
                              style: TextStyle(fontSize: 12)),
                        ),
                      ],
                    ),
                  )
                else
                  OutlinedButton.icon(
                    onPressed: _pickFile,
                    icon: const Icon(Icons.upload_file_rounded, size: 18),
                    label: const Text('Attach File (Document, PDF, Image)'),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),

                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: _submitting ? null : _submit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: _submitting
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.2,
                              color: Colors.white,
                            ),
                          )
                        : Text(
                            _existingSubmission != null
                                ? 'Update Submission'
                                : 'Turn In Assignment',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
