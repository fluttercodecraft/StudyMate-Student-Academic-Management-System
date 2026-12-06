import 'dart:async';
import 'package:flutter/material.dart';
import 'package:study_mate/core/constants/app_constants.dart';
import 'package:study_mate/core/services/supabase_auth_compat.dart';
import 'package:study_mate/core/services/supabase_database.dart';
import 'package:study_mate/core/theme/app_colors.dart';
import 'package:study_mate/core/utils/date_formatter.dart';
import 'package:study_mate/core/utils/file_helper.dart';
import 'package:study_mate/core/utils/ui_helper.dart';
import 'package:study_mate/core/widgets/academic_picker.dart';
import 'package:study_mate/core/widgets/custom_app_bar.dart';
import 'package:study_mate/core/widgets/custom_button.dart';
import 'package:study_mate/core/widgets/custom_card.dart';
import 'package:study_mate/core/widgets/custom_dropdown.dart';
import 'package:study_mate/core/widgets/custom_text_field.dart';
import 'package:study_mate/core/widgets/empty_state.dart';
import 'package:study_mate/features/teacher/widgets/teacher_course_picker.dart';
import 'package:study_mate/services/notification_service.dart';

class TeacherMarksScreen extends StatefulWidget {
  const TeacherMarksScreen({super.key});

  @override
  State<TeacherMarksScreen> createState() => _TeacherMarksScreenState();
}

class _TeacherMarksScreenState extends State<TeacherMarksScreen> {
  String? _dept;
  int? _sem;
  String? _section;

  List<Map<String, String>> _courses = [];
  bool _loadingCourses = true;
  String? _courseId;
  String _type = AppConstants.assessmentTypes.first;

  final _titleCtrl = TextEditingController();
  final _totalCtrl = TextEditingController(text: '100');
  final Map<String, TextEditingController> _ctrls = {};
  Timer? _debounce;

  bool _existing = false;
  bool _saving = false;

  bool get _ready => _dept != null && _sem != null && _section != null;

  @override
  void initState() {
    super.initState();
    _loadCourses();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _titleCtrl.dispose();
    _totalCtrl.dispose();
    for (final c in _ctrls.values) {
      c.dispose();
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

  String _sheetId() {
    final slug = _titleCtrl.text
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]'), '');
    final deptIndex = Academic.departments.indexOf(_dept!);
    return '${_courseId}_${_type.toLowerCase()}'
        '${slug.isEmpty ? '' : '_$slug'}_d${deptIndex}s$_sem$_section';
  }

  TextEditingController _ctrl(String id) =>
      _ctrls.putIfAbsent(id, () => TextEditingController());

  Future<void> _reload() async {
    for (final c in _ctrls.values) {
      c.clear();
    }
    setState(() => _existing = false);
    if (!_ready || _courseId == null) return;

    try {
      final snap =
          await SupabaseDatabase.instance.ref('marks/${_sheetId()}').get();
      if (!mounted || !snap.exists || snap.value is! Map) return;

      final m = snap.value as Map;
      final recs = m['records'];
      setState(() {
        _existing = true;
        if (m['totalMarks'] != null) {
          _totalCtrl.text = m['totalMarks'].toString();
        }
        if (recs is Map) {
          recs.forEach((uid, rec) {
            if (rec is Map && rec['obtained'] != null) {
              _ctrl(uid.toString()).text = rec['obtained'].toString();
            }
          });
        }
      });
    } catch (_) {}
  }

  void _reloadSoon() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), _reload);
  }

  Future<void> _save(List<({String id, String name})> students) async {
    final user = SupabaseAuthCompat.instance.currentUser;
    if (user == null) {
      return UiHelper.showSnackBar(context, 'Please log in again.');
    }
    if (_courseId == null) {
      return UiHelper.showSnackBar(context, 'Please choose a course first.');
    }

    final total = double.tryParse(_totalCtrl.text.trim());
    if (total == null || total <= 0) {
      return UiHelper.showSnackBar(
        context,
        'Enter the total marks (a number above 0).',
      );
    }

    final records = <String, Map<String, Object?>>{};
    for (final s in students) {
      final text = _ctrls[s.id]?.text.trim() ?? '';
      if (text.isEmpty) continue;

      final v = double.tryParse(text);
      if (v == null || v < 0 || v > total) {
        return UiHelper.showSnackBar(
          context,
          '${s.name}: enter a number from 0 to ${DateFormatter.formatNumber(total)}.',
        );
      }
      records[s.id] = {'obtained': v, 'name': s.name};
    }

    if (records.isEmpty) {
      return UiHelper.showSnackBar(
        context,
        'Enter marks for at least one student.',
      );
    }

    setState(() => _saving = true);

    try {
      final course = _courses.firstWhere((c) => c['id'] == _courseId);
      await SupabaseDatabase.instance.ref('marks/${_sheetId()}').set({
        'sheetId': _sheetId(),
        'courseId': _courseId,
        'courseName': course['name'],
        'type': _type,
        'title': _titleCtrl.text.trim(),
        'totalMarks': total,
        'department': _dept,
        'semester': _sem,
        'section': _section,
        'teacherId': user.uid,
        'updatedAt': ServerValue.timestamp,
        'records': records,
      });

      if (!mounted) return;
      setState(() {
        _saving = false;
        _existing = true;
      });

      for (final studentId in records.keys) {
        final obtained = records[studentId]?['obtained'];
        NotificationService.sendNotification(
          userId: studentId,
          title: 'Marks Published: ${course['name']}',
          message:
              'Your marks for $_type have been published: $obtained/$total.',
          type: 'mark',
          relatedId: _sheetId(),
        );
      }
      UiHelper.showSnackBar(
        context,
        'Marks saved for ${records.length} students.',
        isSuccess: true,
      );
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
      body: StreamBuilder<DatabaseEvent>(
        stream: SupabaseDatabase.instance.ref('users').onValue,
        builder: (_, snap) {
          final students = <({String id, String name, String email})>[];
          final raw = snap.data?.snapshot.value;

          if (_ready && raw is Map) {
            raw.forEach((uid, value) {
              if (value is Map &&
                  value['role']?.toString().toLowerCase() == 'student' &&
                  value['department']?.toString() == _dept &&
                  value['semester']?.toString() == '$_sem' &&
                  (value['section']?.toString().toUpperCase() ?? '') ==
                      _section) {
                students.add((
                  id: uid.toString(),
                  name: (value['name'] ?? value['email'] ?? 'Student')
                      .toString(),
                  email: (value['email'] ?? '').toString(),
                ));
              }
            });
            students.sort(
              (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
            );
          }

          final canSave = _ready && students.isNotEmpty && _courseId != null;

          return Column(
            children: [
              const AppGradientHeader(
                title: 'Marks',
                subtitle: 'Department  →  Semester  →  Section',
                gradientColors: AppGradientHeader.teacherGradient,
              ),
              Expanded(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 720),
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
                      children: [
                        AcademicPicker(
                          accent: AppColors.secondary,
                          department: _dept,
                          semester: _sem,
                          section: _section,
                          onDepartment: (v) {
                            setState(() => _dept = v);
                            _reload();
                          },
                          onSemester: (v) {
                            setState(() => _sem = v);
                            _reload();
                          },
                          onSection: (v) {
                            setState(() => _section = v);
                            _reload();
                          },
                        ),
                        const SizedBox(height: 16),
                        ..._content(students),
                      ],
                    ),
                  ),
                ),
              ),
              if (_ready)
                SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 14),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 720),
                        child: AppButton(
                          label: _courseId == null
                              ? 'Choose a course to save'
                              : _existing
                                  ? 'Update Marks'
                                  : 'Save Marks',
                          backgroundColor: AppColors.secondary,
                          isLoading: _saving,
                          onPressed: canSave
                              ? () => _save([
                                    for (final s in students)
                                      (id: s.id, name: s.name),
                                  ])
                              : null,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  List<Widget> _content(
    List<({String id, String name, String email})> students,
  ) {
    if (!_ready) {
      return const [
        SizedBox(height: 40),
        EmptyState(
          icon: Icons.touch_app_rounded,
          title: 'Select a section',
          message: 'Choose a department, semester and section to enter marks.',
          accentColor: AppColors.secondary,
        ),
      ];
    }

    final total = double.tryParse(_totalCtrl.text.trim()) ?? 0;
    final entered = <double>[];
    for (final s in students) {
      final v = double.tryParse(_ctrls[s.id]?.text.trim() ?? '');
      if (v != null) entered.add(v);
    }
    final average = entered.isEmpty
        ? null
        : entered.reduce((a, b) => a + b) / entered.length;

    return [
      TeacherCourseField(
        loading: _loadingCourses,
        courses: _courses,
        selectedCourseId: _courseId,
        label: 'Course',
        emptyMessage:
            'You have no courses yet. Create a course first, then enter marks.',
        onChanged: (v) {
          setState(() => _courseId = v);
          _reload();
        },
      ),
      const SizedBox(height: 12),
      Row(
        children: [
          Expanded(
            flex: 5,
            child: AppDropdown<String>(
              value: _type,
              label: 'Assessment',
              focusColor: AppColors.secondary,
              isDense: true,
              items: AppConstants.assessmentTypes
                  .map(
                    (t) => DropdownMenuItem(
                      value: t,
                      child: Text(t, style: const TextStyle(fontSize: 14)),
                    ),
                  )
                  .toList(),
              onChanged: (v) {
                setState(() => _type = v ?? AppConstants.assessmentTypes.first);
                _reload();
              },
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 3,
            child: AppTextField(
              controller: _totalCtrl,
              label: 'Total marks',
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              focusColor: AppColors.secondary,
              isDense: true,
              onChanged: (_) => setState(() {}),
            ),
          ),
        ],
      ),
      const SizedBox(height: 12),
      AppTextField(
        controller: _titleCtrl,
        label: 'Title (optional, e.g. "Quiz 2")',
        focusColor: AppColors.secondary,
        isDense: true,
        onChanged: (_) => _reloadSoon(),
      ),
      const SizedBox(height: 18),
      if (students.isEmpty)
        EmptyState(
          icon: Icons.groups_rounded,
          title: 'No students in this section yet',
          message:
              'Students appear here after they register as $_dept, Semester $_sem, Section $_section.',
          accentColor: AppColors.secondary,
        )
      else ...[
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.secondary.withValues(alpha: .08),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.insights_rounded,
                color: AppColors.secondary,
                size: 20,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  '${entered.length} of ${students.length} graded'
                  '${average == null ? '' : '   •   Class average ${DateFormatter.formatNumber(average)}'
                      '${total > 0 ? ' / ${DateFormatter.formatNumber(total)}' : ''}'}'
                  '${_existing ? '   •   already saved' : ''}',
                  style: const TextStyle(
                    color: AppColors.secondary,
                    fontWeight: FontWeight.w600,
                    fontSize: 12.5,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        ...students.map((s) => _studentRow(s, total)),
      ],
    ];
  }

  Widget _studentRow(
    ({String id, String name, String email}) s,
    double total,
  ) {
    return AppCard(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
      margin: const EdgeInsets.only(bottom: 10),
      hasShadow: false,
      borderRadius: 16,
      borderColor: AppColors.borderLight,
      child: Row(
        children: [
          CircleAvatar(
            radius: 19,
            backgroundColor: AppColors.secondary.withValues(alpha: .12),
            child: Text(
              FileHelper.firstInitial(s.name, fallback: 'S'),
              style: const TextStyle(
                color: AppColors.secondary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                    color: AppColors.teacherDark,
                  ),
                ),
                if (s.email.isNotEmpty)
                  Text(
                    s.email,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 11.5,
                    ),
                  ),
              ],
            ),
          ),
          SizedBox(
            width: 72,
            child: TextField(
              controller: _ctrl(s.id),
              textAlign: TextAlign.center,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              onChanged: (_) => setState(() {}),
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
              decoration: InputDecoration(
                hintText: '—',
                isDense: true,
                filled: true,
                fillColor: AppColors.teacherBackground,
                contentPadding: const EdgeInsets.symmetric(vertical: 11),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(11),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(11),
                  borderSide: const BorderSide(
                    color: AppColors.secondary,
                    width: 1.5,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 42,
            child: Text(
              '/ ${total > 0 ? DateFormatter.formatNumber(total) : '-'}',
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
