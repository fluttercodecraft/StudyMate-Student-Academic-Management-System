import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:study_mate/core/services/supabase_service.dart';
import 'package:study_mate/models/course.dart';

/// Supabase-backed course operations. RLS limits teachers to their own writes.
class CourseService {
  SupabaseClient get _client => SupabaseService.client;

  Future<List<CourseModel>> getCourses({String? teacherId}) async {
    var query = _client.from('courses').select();
    if (teacherId != null && teacherId.isNotEmpty) {
      query = query.or('teacher_id.eq.$teacherId,teacherId.eq.$teacherId');
    }
    final rows = await query.order('created_at', ascending: false);
    return rows.map(_fromRow).toList();
  }

  Future<CourseModel> addCourse({
    required String courseName,
    required String courseCode,
    required String description,
    required String teacherId,
    required String teacherName,
    String? department,
    int? semester,
  }) async {
    final payload = {
      'courseName': courseName.trim(),
      'course_name': courseName.trim(),
      'courseCode': courseCode.trim(),
      'course_code': courseCode.trim(),
      'description': description.trim(),
      'teacherId': teacherId,
      'teacher_id': teacherId,
      'teacherName': teacherName.trim(),
      'teacher_name': teacherName.trim(),
      'department': department,
      'semester': semester?.toString(),
      'studentIds': <String>[],
      'student_ids': <String>[],
      'isActive': true,
      'is_active': true,
    };
    final row = await _client
        .from('courses')
        .insert(payload)
        .select()
        .single();
    return _fromRow(row);
  }

  Future<void> deleteCourse(String courseId) async {
    await _client.from('courses').delete().eq('id', courseId);
  }

  Future<CourseModel?> getCourseById(String courseId) async {
    final row = await _client
        .from('courses')
        .select()
        .eq('id', courseId)
        .maybeSingle();
    return row == null ? null : _fromRow(row);
  }

  Future<bool> isEnrolled({
    required String courseId,
    required String studentId,
  }) async {
    final row = await _client
        .from('enrollments')
        .select('id')
        .eq('course_id', courseId)
        .eq('student_id', studentId)
        .maybeSingle();
    return row != null;
  }

  Future<void> enrollStudent({
    required String courseId,
    required String studentId,
  }) async {
    await _client.from('enrollments').insert({
      'courseId': courseId,
      'course_id': courseId,
      'studentId': studentId,
      'student_id': studentId,
    });
  }

  Future<void> unenrollStudent({
    required String courseId,
    required String studentId,
  }) async {
    await _client
        .from('enrollments')
        .delete()
        .eq('course_id', courseId)
        .eq('student_id', studentId);
  }

  CourseModel _fromRow(Map<String, dynamic> row) {
    final rawStudents = row['student_ids'] ?? row['studentIds'];
    final students = rawStudents is List
        ? rawStudents.map((value) => value.toString()).toList()
        : <String>[];

    return CourseModel(
      id: (row['id'] ?? row['course_id'] ?? row['courseId'] ?? '').toString(),
      courseName: (row['course_name'] ?? row['courseName'] ?? '').toString(),
      courseCode: (row['course_code'] ?? row['courseCode'] ?? '').toString(),
      description: (row['description'] ?? '').toString(),
      teacherId: (row['teacher_id'] ?? row['teacherId'] ?? '').toString(),
      teacherName: (row['teacher_name'] ?? row['teacherName'] ?? 'Teacher')
          .toString(),
      department: row['department']?.toString(),
      semester: int.tryParse(row['semester']?.toString() ?? ''),
      enrolledStudentIds: students,
    );
  }
}
