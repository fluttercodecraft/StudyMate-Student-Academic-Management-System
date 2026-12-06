/// Individual student mark record inside a [MarkSheetModel].
class MarkStudentRecord {
  final num obtained;
  final String studentName;

  const MarkStudentRecord({
    required this.obtained,
    required this.studentName,
  });
}

/// Assessment marks sheet for a class section.
class MarkSheetModel {
  final String id;
  final String courseId;
  final String courseName;
  final String type;
  final String title;
  final num totalMarks;
  final String department;
  final int semester;
  final String section;
  final String teacherId;
  final DateTime updatedAt;
  final Map<String, MarkStudentRecord> records;

  const MarkSheetModel({
    required this.id,
    required this.courseId,
    required this.courseName,
    required this.type,
    required this.title,
    required this.totalMarks,
    required this.department,
    required this.semester,
    required this.section,
    required this.teacherId,
    required this.updatedAt,
    required this.records,
  });
}

