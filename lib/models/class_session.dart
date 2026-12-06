/// Represents a scheduled class session on the timetable.
class ClassSessionModel {
  final String id;
  final String courseId;
  final String subject;
  final String teacher;
  final String teacherId;
  final String room;
  final String department;
  final int semester;
  final String section;
  final DateTime startAt;
  final DateTime endAt;

  const ClassSessionModel({
    required this.id,
    required this.courseId,
    required this.subject,
    required this.teacher,
    required this.teacherId,
    required this.room,
    required this.department,
    required this.semester,
    required this.section,
    required this.startAt,
    required this.endAt,
  });
}

