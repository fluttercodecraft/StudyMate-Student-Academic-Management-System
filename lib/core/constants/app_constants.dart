/// Application-wide constant values used across StudyMate.
class AppConstants {
  AppConstants._();

  static const String appName = 'StudyMate';
  static const String appTagline = 'Your Academic Companion';
  static const String appSubtitle = 'Learn • Manage • Succeed';

  static const String roleStudent = 'student';
  static const String roleTeacher = 'teacher';
  static const String roleAdmin = 'administrator';

  static const int requiredAttendancePercent = 75;
  static const int maxPdfSizeBytes = 3 * 1024 * 1024;
  static const int maxWeeklyClassRepeats = 16;

  static const List<int> defaultSemesters = [1, 2, 3, 4, 5, 6, 7, 8];
  static const List<String> defaultSections = ['A', 'B', 'C', 'D'];
  static const List<String> assessmentTypes = [
    'Quiz',
    'Assignment',
    'Midterm',
    'Final',
    'Lab',
    'Project',
  ];
}

