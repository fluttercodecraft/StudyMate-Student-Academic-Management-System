import 'package:flutter/material.dart';
import 'package:study_mate/features/academics/screens/academic_management_screen.dart';
import 'package:study_mate/features/admin/screens/admin_dashboard_screen.dart';
import 'package:study_mate/features/auth/screens/login_screen.dart';
import 'package:study_mate/features/student/screens/notes_screen.dart';
import 'package:study_mate/features/student/screens/profile_screen.dart';
import 'package:study_mate/features/student/screens/student_dashboard_screen.dart';
import 'package:study_mate/features/teacher/screens/add_course_screen.dart';
import 'package:study_mate/features/teacher/screens/my_courses_screen.dart';
import 'package:study_mate/features/teacher/screens/teacher_assignments_screen.dart';
import 'package:study_mate/features/teacher/screens/teacher_attendance_screen.dart';
import 'package:study_mate/features/teacher/screens/teacher_classes_screen.dart';
import 'package:study_mate/features/teacher/screens/teacher_dashboard_screen.dart';
import 'package:study_mate/features/teacher/screens/teacher_marks_screen.dart';
import 'package:study_mate/features/teacher/screens/teacher_notes_screen.dart';
import 'package:study_mate/features/teacher/screens/teacher_quizzes_screen.dart';

/// Centralized named routes for StudyMate navigation.
class AppRoutes {
  AppRoutes._();

  static const String login = '/login';
  static const String studentDashboard = '/studentDashboard';
  static const String teacherDashboard = '/teacherDashboard';
  static const String adminDashboard = '/adminDashboard';
  static const String academics = '/academics';
  static const String createCourse = '/createCourse';
  static const String teacherCourses = '/teacherCourses';
  static const String studentNotes = '/studentNotes';
  static const String studentProfile = '/studentProfile';
  static const String teacherProfile = '/teacherProfile';
  static const String adminProfile = '/adminProfile';
  static const String teacherAssignments = '/teacherAssignments';
  static const String teacherNotes = '/teacherNotes';
  static const String teacherQuizzes = '/teacherQuizzes';
  static const String teacherAttendance = '/teacherAttendance';
  static const String teacherMarks = '/teacherMarks';
  static const String teacherClasses = '/teacherClasses';

  static Map<String, WidgetBuilder> get routes => {
        login: (_) => const LoginScreen(),
        studentDashboard: (_) => const StudentDashboardScreen(),
        teacherDashboard: (_) => const TeacherDashboard(),
        adminDashboard: (_) => const AdminDashboardScreen(),
        academics: (_) => const AcademicManagementScreen(),
        createCourse: (_) => const AddCourseScreen(),
        teacherCourses: (_) => const MyCoursesScreen(),
        studentNotes: (_) => const NotesScreen(),
        studentProfile: (_) => const StudentProfileScreen(),
        teacherProfile: (_) => const StudentProfileScreen(),
        adminProfile: (_) => const StudentProfileScreen(),
        teacherAssignments: (_) => const TeacherAssignmentsScreen(),
        teacherNotes: (_) => const TeacherNotesScreen(),
        teacherQuizzes: (_) => const TeacherQuizzesScreen(),
        teacherAttendance: (_) => const TeacherAttendanceScreen(),
        teacherMarks: (_) => const TeacherMarksScreen(),
        teacherClasses: (_) => const TeacherClassesScreen(),
      };
}

