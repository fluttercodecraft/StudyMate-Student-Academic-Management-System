/// Represents a course taught by a teacher.
class CourseModel {
  final String id;
  final String courseName;
  final String courseCode;
  final String description;
  final String teacherId;
  final String teacherName;
  final String? department;
  final int? semester;
  final List<String> enrolledStudentIds;

  const CourseModel({
    required this.id,
    required this.courseName,
    required this.courseCode,
    required this.description,
    required this.teacherId,
    required this.teacherName,
    this.department,
    this.semester,
    this.enrolledStudentIds = const [],
  });

  bool isEnrolled(String studentId) => enrolledStudentIds.contains(studentId);

  CourseModel copyWith({
    String? id,
    String? courseName,
    String? courseCode,
    String? description,
    String? teacherId,
    String? teacherName,
    String? department,
    int? semester,
    List<String>? enrolledStudentIds,
  }) {
    return CourseModel(
      id: id ?? this.id,
      courseName: courseName ?? this.courseName,
      courseCode: courseCode ?? this.courseCode,
      description: description ?? this.description,
      teacherId: teacherId ?? this.teacherId,
      teacherName: teacherName ?? this.teacherName,
      department: department ?? this.department,
      semester: semester ?? this.semester,
      enrolledStudentIds: enrolledStudentIds ?? this.enrolledStudentIds,
    );
  }
}

