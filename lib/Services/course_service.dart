import 'package:study_mate/data/dummy_data.dart';
import 'package:study_mate/models/course.dart';

/// Frontend course service delegating to [AppDataStore].
class CourseService {
  final AppDataStore _store = AppDataStore.instance;

  List<CourseModel> getCourses() => _store.courses;

  void addCourse({
    required String courseName,
    required String courseCode,
    required String description,
    required String teacherId,
    required String teacherName,
    String? department,
    int? semester,
  }) {
    _store.addCourse(
      courseName: courseName,
      courseCode: courseCode,
      description: description,
      teacherId: teacherId,
      teacherName: teacherName,
      department: department,
      semester: semester,
    );
  }

  void deleteCourse(String courseId) {
    _store.deleteCourse(courseId);
  }
}
