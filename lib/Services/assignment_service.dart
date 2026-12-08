import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:study_mate/core/services/supabase_service.dart';
import 'package:study_mate/models/assignment.dart';

class AssignmentService {
  SupabaseClient get _client => SupabaseService.client;

  Future<List<AssignmentModel>> getStudentAssignments() async {
    final rows = await _client
        .from('assignments')
        .select()
        .order('due_date', ascending: true);
    return rows.map(_assignmentFromRow).toList();
  }

  Future<List<AssignmentModel>> getTeacherAssignments(
    String teacherId,
  ) async {
    final rows = await _client
        .from('assignments')
        .select()
        .or('teacher_id.eq.$teacherId,teacherId.eq.$teacherId')
        .order('due_date', ascending: true);
    return rows.map(_assignmentFromRow).toList();
  }

  Future<AssignmentSubmissionModel?> getStudentSubmission({
    required String assignmentId,
    required String studentId,
  }) async {
    final row = await _client
        .from('assignment_submissions')
        .select()
        .eq('assignment_id', assignmentId)
        .eq('student_id', studentId)
        .maybeSingle();
    if (row == null) return null;
    final profiles = await _client
        .from('profiles')
        .select('name')
        .eq('id', studentId)
        .maybeSingle();
    return _submissionFromRow(
      row,
      (profiles?['name'] ?? 'Student').toString(),
    );
  }

  Future<AssignmentSubmissionModel> submitStudentWork({
    required AssignmentModel assignment,
    required String studentId,
    required String studentName,
    required String submissionText,
    PlatformFile? file,
    String? existingFileName,
    String? existingFilePath,
  }) async {
    var fileName = existingFileName;
    var filePath = existingFilePath;

    if (file != null) {
      final bytes = file.bytes;
      if (bytes == null) {
        throw const FormatException('Could not read the selected file.');
      }
      final safeName = file.name.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
      fileName = file.name;
      filePath = '$studentId/${assignment.id}/${DateTime.now().microsecondsSinceEpoch}_$safeName';
      await _client.storage.from('assignment-files').uploadBinary(
            filePath,
            bytes,
            fileOptions: const FileOptions(upsert: false),
          );
    }

    final payload = {
      'assignmentId': assignment.id,
      'assignment_id': assignment.id,
      'studentId': studentId,
      'student_id': studentId,
      'studentName': studentName,
      'student_name': studentName,
      'submissionText': submissionText.trim(),
      'submission_text': submissionText.trim(),
      'fileName': fileName,
      'file_name': fileName,
      'file_path': filePath,
      'submittedAt': DateTime.now().toUtc().toIso8601String(),
      'submitted_at': DateTime.now().toUtc().toIso8601String(),
    };

    final existing = await _client
        .from('assignment_submissions')
        .select('id,file_path')
        .eq('assignment_id', assignment.id)
        .eq('student_id', studentId)
        .maybeSingle();

    final Map<String, dynamic> row;
    if (existing == null) {
      row = await _client
          .from('assignment_submissions')
          .insert(payload)
          .select()
          .single();
    } else {
      row = await _client
          .from('assignment_submissions')
          .update(payload)
          .eq('id', existing['id'])
          .select()
          .single();
    }

    try {
      await _client.rpc(
        'notify_assignment_teacher',
        params: {
          'p_assignment_id': assignment.id,
          'p_title': 'New assignment submission',
          'p_message': '$studentName submitted "${assignment.title}".',
        },
      );
    } catch (error) {
      debugPrint('Assignment submitted, but teacher notification failed: $error');
    }

    return _submissionFromRow(row, studentName);
  }

  Future<List<AssignmentSubmissionModel>> getTeacherSubmissions(
    String assignmentId,
  ) async {
    final rows = await _client
        .from('assignment_submissions')
        .select()
        .eq('assignment_id', assignmentId)
        .order('submitted_at', ascending: false);
    final ids = rows
        .map((row) => (row['student_id'] ?? row['studentId']).toString())
        .where((id) => id.isNotEmpty)
        .toSet()
        .toList();

    final names = <String, String>{};
    if (ids.isNotEmpty) {
      final profiles = await _client
          .from('profiles')
          .select('id,name')
          .inFilter('id', ids);
      for (final profile in profiles) {
        names[profile['id'].toString()] =
            (profile['name'] ?? 'Student').toString();
      }
    }

    return rows.map((row) {
      final studentId =
          (row['student_id'] ?? row['studentId'] ?? '').toString();
      return _submissionFromRow(row, names[studentId] ?? 'Student');
    }).toList();
  }

  Future<void> gradeSubmission({
    required String submissionId,
    required num marks,
    required String feedback,
  }) async {
    await _client.from('assignment_submissions').update({
      'marks': marks,
      'feedback': feedback.trim(),
    }).eq('id', submissionId);
  }

  Future<void> deleteAssignment(String assignmentId) async {
    await _client.from('assignments').delete().eq('id', assignmentId);
  }

  AssignmentModel _assignmentFromRow(Map<String, dynamic> row) {
    return AssignmentModel(
      id: (row['id'] ?? row['assignment_id'] ?? row['assignmentId'] ?? '')
          .toString(),
      title: (row['title'] ?? '').toString(),
      description: (row['description'] ?? '').toString(),
      courseId: (row['course_id'] ?? row['courseId'] ?? '').toString(),
      courseName:
          (row['course_name'] ?? row['courseName'] ?? 'Course').toString(),
      dueDate: DateTime.tryParse(
            (row['due_date'] ?? row['dueDate'] ?? '').toString(),
          ) ??
          DateTime.now(),
      teacherId: (row['teacher_id'] ?? row['teacherId'] ?? '').toString(),
      department: (row['department'] ?? '').toString(),
      semester: int.tryParse(row['semester']?.toString() ?? '') ?? 1,
      section: (row['section'] ?? '').toString(),
      createdAt: DateTime.tryParse(
            (row['created_at'] ?? row['createdAt'] ?? '').toString(),
          ) ??
          DateTime.now(),
    );
  }

  AssignmentSubmissionModel _submissionFromRow(
    Map<String, dynamic> row,
    String studentName,
  ) {
    return AssignmentSubmissionModel(
      id: (row['id'] ?? '').toString(),
      assignmentId:
          (row['assignment_id'] ?? row['assignmentId'] ?? '').toString(),
      studentId: (row['student_id'] ?? row['studentId'] ?? '').toString(),
      studentName: studentName,
      submissionText:
          (row['submission_text'] ?? row['submissionText'] ?? '').toString(),
      fileName: (row['file_name'] ?? row['fileName'])?.toString(),
      filePath: row['file_path']?.toString(),
      submittedAt: DateTime.tryParse(
            (row['submitted_at'] ?? row['submittedAt'] ?? '').toString(),
          ) ??
          DateTime.now(),
      marks: num.tryParse(row['marks']?.toString() ?? ''),
      feedback: row['feedback']?.toString(),
    );
  }
}
