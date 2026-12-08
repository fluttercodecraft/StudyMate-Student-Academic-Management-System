/// Represents an assignment created by a teacher.
class AssignmentModel {
  final String id;
  final String title;
  final String description;
  final String courseId;
  final String courseName;
  final DateTime dueDate;
  final String teacherId;
  final String department;
  final int semester;
  final String section;
  final DateTime createdAt;

  const AssignmentModel({
    required this.id,
    required this.title,
    required this.description,
    required this.courseId,
    required this.courseName,
    required this.dueDate,
    required this.teacherId,
    required this.department,
    required this.semester,
    required this.section,
    required this.createdAt,
  });
}

/// Represents a student's submission for an [AssignmentModel].
class AssignmentSubmissionModel {
  final String id;
  final String assignmentId;
  final String studentId;
  final String studentName;
  final String submissionText;
  final String? fileName;
  final String? filePath;
  final DateTime submittedAt;
  final num? marks;
  final String? feedback;

  const AssignmentSubmissionModel({
    required this.id,
    required this.assignmentId,
    required this.studentId,
    required this.studentName,
    required this.submissionText,
    this.fileName,
    this.filePath,
    required this.submittedAt,
    this.marks,
    this.feedback,
  });

  AssignmentSubmissionModel copyWith({
    String? submissionText,
    String? fileName,
    DateTime? submittedAt,
    num? marks,
    String? feedback,
  }) {
    return AssignmentSubmissionModel(
      id: id,
      assignmentId: assignmentId,
      studentId: studentId,
      studentName: studentName,
      submissionText: submissionText ?? this.submissionText,
      fileName: fileName ?? this.fileName,
      filePath: filePath ?? this.filePath,
      submittedAt: submittedAt ?? this.submittedAt,
      marks: marks ?? this.marks,
      feedback: feedback ?? this.feedback,
    );
  }
}

