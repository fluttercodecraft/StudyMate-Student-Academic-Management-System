/// Represents one attendance entry for a student on a given date and course.
class AttendanceRecordModel {
  final String id;
  final String studentId;
  final String studentName;
  final String department;
  final int semester;
  final String section;
  final String courseId;
  final String courseName;
  final String teacherId;
  final String date;
  final DateTime timestamp;
  final String status;

  const AttendanceRecordModel({
    required this.id,
    required this.studentId,
    required this.studentName,
    required this.department,
    required this.semester,
    required this.section,
    required this.courseId,
    required this.courseName,
    required this.teacherId,
    required this.date,
    required this.timestamp,
    required this.status,
  });
}

