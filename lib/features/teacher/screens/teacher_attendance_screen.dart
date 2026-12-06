import 'package:flutter/material.dart';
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
import 'package:study_mate/core/widgets/empty_state.dart';
import 'package:study_mate/features/teacher/widgets/teacher_course_picker.dart';

class TeacherAttendanceScreen extends StatefulWidget {
  const TeacherAttendanceScreen({super.key});

  @override
  State<TeacherAttendanceScreen> createState() =>
      _TeacherAttendanceScreenState();
}

class _TeacherAttendanceScreenState extends State<TeacherAttendanceScreen> {
  String? _selectedDepartment;
  int? _selectedSemester;
  String? _selectedSection;
  DateTime _selectedDate = DateTime.now();

  String? _courseId;
  String? _courseName;
  List<Map<String, String>> _courses = [];
  bool _loadingCourses = true;
  bool _saving = false;

  final Map<String, String> _attendanceState = {};

  @override
  void initState() {
    super.initState();
    _loadCourses();
  }

  Future<void> _loadCourses() async {
    try {
      final list = await loadTeacherCourses();
      if (!mounted) return;
      setState(() {
        _courses = list;
        if (list.isNotEmpty) {
          _courseId = list.first['id'];
          _courseName = list.first['name'];
        }
        _loadingCourses = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loadingCourses = false);
    }
  }

  Future<void> _saveAttendance(List<Map<String, dynamic>> students) async {
    if (students.isEmpty) {
      UiHelper.showSnackBar(
        context,
        'No students to mark attendance for.',
        isSuccess: false,
      );
      return;
    }

    setState(() => _saving = true);

    try {
      final dateStr = DateFormatter.dateKey(_selectedDate);
      final teacherId = SupabaseAuthCompat.instance.currentUser?.uid ?? '';
      final updates = <String, dynamic>{};

      for (final student in students) {
        final sid = (student['uid'] ?? student['id'] ?? '').toString();
        if (sid.isEmpty) continue;

        final status = _attendanceState[sid] ?? 'present';
        final key = '${sid}_${dateStr}_${_courseId ?? 'general'}';

        updates['attendance/$key'] = {
          'id': key,
          'studentId': sid,
          'studentName': student['name'] ?? 'Student',
          'department': _selectedDepartment ?? student['department'] ?? '',
          'semester': _selectedSemester ?? student['semester'],
          'section': _selectedSection ?? student['section'] ?? '',
          'courseId': _courseId ?? '',
          'courseName': _courseName ?? 'General Attendance',
          'teacherId': teacherId,
          'date': dateStr,
          'timestamp': _selectedDate.millisecondsSinceEpoch,
          'status': status,
        };
      }

      await SupabaseDatabase.instance.ref().update(updates);
      if (mounted) {
        UiHelper.showSnackBar(
          context,
          'Attendance saved successfully!',
          isSuccess: true,
        );
      }
    } catch (e) {
      if (mounted) {
        UiHelper.showSnackBar(
          context,
          'Failed to save attendance: $e',
          isSuccess: false,
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _markAll(List<Map<String, dynamic>> students, String status) {
    setState(() {
      for (final s in students) {
        final id = (s['uid'] ?? s['id'] ?? '').toString();
        if (id.isNotEmpty) _attendanceState[id] = status;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          const AppGradientHeader(
            title: 'Mark Attendance',
            subtitle: 'Track and record student presence',
            gradientColors: AppGradientHeader.teacherGradient,
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 90),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _filterCard(),
                  const SizedBox(height: 18),
                  _studentsSection(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _filterCard() {
    return AppCard(
      padding: const EdgeInsets.all(18),
      margin: EdgeInsets.zero,
      borderRadius: 20,
      borderColor: AppColors.border,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Select Class & Date',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.teacherDark,
            ),
          ),
          const SizedBox(height: 14),
          if (!_loadingCourses && _courses.isNotEmpty) ...[
            TeacherCourseField(
              loading: _loadingCourses,
              courses: _courses,
              selectedCourseId: _courseId,
              label: 'Course',
              onChanged: (v) {
                setState(() {
                  _courseId = v;
                  _courseName = _courses.firstWhere(
                    (c) => c['id'] == v,
                    orElse: () => {'name': 'Course'},
                  )['name'];
                });
              },
            ),
            const SizedBox(height: 12),
          ],
          AcademicPicker(
            department: _selectedDepartment,
            semester: _selectedSemester,
            section: _selectedSection,
            onDepartment: (v) => setState(() => _selectedDepartment = v),
            onSemester: (v) => setState(() => _selectedSemester = v),
            onSection: (v) => setState(() => _selectedSection = v),
            accent: AppColors.secondary,
          ),
          const SizedBox(height: 14),
          InkWell(
            onTap: () async {
              final picked = await showDatePicker(
                context: context,
                initialDate: _selectedDate,
                firstDate: DateTime(2020),
                lastDate: DateTime(2030),
              );
              if (picked != null) setState(() => _selectedDate = picked);
            },
            borderRadius: BorderRadius.circular(14),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              decoration: BoxDecoration(
                border: Border.all(color: AppColors.border),
                borderRadius: BorderRadius.circular(14),
                color: AppColors.surfaceMuted,
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.calendar_today_rounded,
                    size: 20,
                    color: AppColors.secondary,
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'Date: ${DateFormatter.fullDate(_selectedDate)}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                  const Spacer(),
                  const Icon(
                    Icons.edit_calendar_rounded,
                    size: 18,
                    color: AppColors.textSecondary,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _studentsSection() {
    return StreamBuilder<DatabaseEvent>(
      stream: SupabaseDatabase.instance.ref('users').onValue,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.all(30),
            child: LoadingState(color: AppColors.secondary),
          );
        }

        final raw = snapshot.data?.snapshot.value;
        final students = <Map<String, dynamic>>[];

        if (raw is Map) {
          raw.forEach((k, v) {
            if (v is Map && v['role']?.toString().toLowerCase() == 'student') {
              final s = Map<String, dynamic>.from(v);
              s['uid'] = s['uid'] ?? k;

              var matches = true;
              if (_selectedDepartment != null &&
                  _selectedDepartment!.isNotEmpty &&
                  s['department']?.toString() != _selectedDepartment) {
                matches = false;
              }
              if (_selectedSemester != null &&
                  s['semester']?.toString() != _selectedSemester.toString()) {
                matches = false;
              }
              if (_selectedSection != null &&
                  _selectedSection!.isNotEmpty &&
                  s['section']?.toString().toUpperCase() !=
                      _selectedSection!.toUpperCase()) {
                matches = false;
              }

              if (matches) students.add(s);
            }
          });
        }

        students.sort(
          (a, b) =>
              (a['name'] ?? '').toString().compareTo((b['name'] ?? '').toString()),
        );

        if (students.isEmpty) {
          return const EmptyState(
            icon: Icons.group_off_rounded,
            title: 'No students found',
            message: 'Try selecting different department or section filters.',
            accentColor: AppColors.secondary,
          );
        }

        var presentCount = 0;
        var absentCount = 0;
        var lateCount = 0;
        for (final s in students) {
          final sid = (s['uid'] ?? '').toString();
          final status = _attendanceState[sid] ?? 'present';
          if (status == 'present') presentCount++;
          if (status == 'absent') absentCount++;
          if (status == 'late') lateCount++;
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  'Students (${students.length})',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: AppColors.teacherDark,
                  ),
                ),
                const Spacer(),
                TextButton.icon(
                  onPressed: () => _markAll(students, 'present'),
                  icon: const Icon(Icons.done_all_rounded, size: 16),
                  label: const Text('All Present'),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.success,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                _badge('Present: $presentCount', AppColors.success),
                const SizedBox(width: 8),
                _badge('Absent: $absentCount', AppColors.error),
                const SizedBox(width: 8),
                _badge('Late: $lateCount', AppColors.warning),
              ],
            ),
            const SizedBox(height: 14),
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: students.length,
              itemBuilder: (_, i) {
                final student = students[i];
                final sid = (student['uid'] ?? '').toString();
                final currentStatus = _attendanceState[sid] ?? 'present';
                final name = (student['name'] ?? 'Student').toString();

                return AppCard(
                  padding: const EdgeInsets.all(14),
                  margin: const EdgeInsets.only(bottom: 10),
                  hasShadow: false,
                  borderRadius: 16,
                  borderColor: AppColors.border,
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 20,
                        backgroundColor:
                            AppColors.secondary.withValues(alpha: 0.12),
                        child: Text(
                          FileHelper.firstInitial(name, fallback: 'S'),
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
                              name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 14.5,
                                color: AppColors.teacherDark,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              Academic.label(student),
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _statusBtn(
                            sid,
                            'present',
                            'P',
                            AppColors.success,
                            currentStatus == 'present',
                          ),
                          const SizedBox(width: 4),
                          _statusBtn(
                            sid,
                            'late',
                            'L',
                            AppColors.warning,
                            currentStatus == 'late',
                          ),
                          const SizedBox(width: 4),
                          _statusBtn(
                            sid,
                            'absent',
                            'A',
                            AppColors.error,
                            currentStatus == 'absent',
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: 20),
            AppButton(
              label: _saving ? 'Saving...' : 'Save Attendance Record',
              icon: Icons.cloud_upload_rounded,
              backgroundColor: AppColors.secondary,
              isLoading: _saving,
              onPressed: () => _saveAttendance(students),
            ),
          ],
        );
      },
    );
  }

  Widget _badge(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _statusBtn(
    String studentId,
    String status,
    String label,
    Color color,
    bool isSelected,
  ) {
    return GestureDetector(
      onTap: () => setState(() => _attendanceState[studentId] = status),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: isSelected ? color : color.withValues(alpha: 0.1),
          shape: BoxShape.circle,
          border: Border.all(
            color: isSelected ? color : color.withValues(alpha: 0.3),
            width: isSelected ? 1.8 : 1,
          ),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              color: isSelected ? AppColors.surface : color,
              fontWeight: FontWeight.w800,
              fontSize: 13,
            ),
          ),
        ),
      ),
    );
  }
}
