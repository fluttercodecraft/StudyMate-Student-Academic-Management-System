import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:study_mate/core/constants/app_constants.dart';
import 'package:study_mate/models/app_notification.dart';
import 'package:study_mate/models/assignment.dart';
import 'package:study_mate/models/attendance_record.dart';
import 'package:study_mate/models/class_session.dart';
import 'package:study_mate/models/course.dart';
import 'package:study_mate/models/mark_entry.dart';
import 'package:study_mate/models/note_item.dart';
import 'package:study_mate/models/quiz.dart';
import 'package:study_mate/models/user_model.dart';

/// Centralized in-memory data store replacing backend calls for frontend-only
/// development. All screens listen to changes through [AppDataStore.instance].
class AppDataStore extends ChangeNotifier {
  AppDataStore._() {
    _seedInitialData();
  }

  static final AppDataStore instance = AppDataStore._();

  UserModel? _currentUser;
  UserModel? get currentUser => _currentUser;

  final List<UserModel> _users = [];
  final List<CourseModel> _courses = [];
  final List<AssignmentModel> _assignments = [];
  final List<AssignmentSubmissionModel> _submissions = [];
  final List<QuizModel> _quizzes = [];
  final List<QuizResultModel> _quizResults = [];
  final List<NoteItemModel> _notes = [];
  final List<ClassSessionModel> _classes = [];
  final List<AttendanceRecordModel> _attendanceRecords = [];
  final List<MarkSheetModel> _markSheets = [];
  final List<AppNotificationModel> _notifications = [];

  List<UserModel> get users => List.unmodifiable(_users);
  List<UserModel> get students =>
      _users.where((u) => u.isStudent).toList(growable: false);
  List<UserModel> get teachers =>
      _users.where((u) => u.isTeacher).toList(growable: false);
  List<CourseModel> get courses => List.unmodifiable(_courses);
  List<AssignmentModel> get assignments => List.unmodifiable(_assignments);
  List<AssignmentSubmissionModel> get submissions =>
      List.unmodifiable(_submissions);
  List<QuizModel> get quizzes => List.unmodifiable(_quizzes);
  List<QuizResultModel> get quizResults => List.unmodifiable(_quizResults);
  List<NoteItemModel> get notes => List.unmodifiable(_notes);
  List<ClassSessionModel> get classes => List.unmodifiable(_classes);
  List<AttendanceRecordModel> get attendanceRecords =>
      List.unmodifiable(_attendanceRecords);
  List<MarkSheetModel> get markSheets => List.unmodifiable(_markSheets);
  List<AppNotificationModel> get notifications =>
      List.unmodifiable(_notifications);

  String _nextId(String prefix) =>
      '${prefix}_${DateTime.now().microsecondsSinceEpoch}';

  void _seedInitialData() {
    final now = DateTime.now();
    final todayMorning = DateTime(now.year, now.month, now.day, 9, 30);
    final todayAfternoon = DateTime(now.year, now.month, now.day, 14, 0);

    _users.addAll([
      const UserModel(
        id: 'stu_demo_1',
        name: 'Ali Khan',
        email: 'student@studymate.edu',
        role: AppConstants.roleStudent,
        department: 'Computer Software Engineering',
        semester: 3,
        section: 'A',
      ),
      const UserModel(
        id: 'stu_demo_2',
        name: 'Sara Ahmed',
        email: 'sara@studymate.edu',
        role: AppConstants.roleStudent,
        department: 'Computer Software Engineering',
        semester: 3,
        section: 'A',
      ),
      const UserModel(
        id: 'stu_demo_3',
        name: 'Hamza Raza',
        email: 'hamza@studymate.edu',
        role: AppConstants.roleStudent,
        department: 'Computer Science',
        semester: 2,
        section: 'B',
      ),
      const UserModel(
        id: 'tea_demo_1',
        name: 'Dr. Ayesha Tariq',
        email: 'teacher@studymate.edu',
        role: AppConstants.roleTeacher,
        department: 'Computer Software Engineering',
        subject: 'Software Engineering Practice',
      ),
      const UserModel(
        id: 'tea_demo_2',
        name: 'Engr. Bilal Afridi',
        email: 'bilal@studymate.edu',
        role: AppConstants.roleTeacher,
        department: 'Electrical Engineering',
        subject: 'Circuit Analysis',
      ),
      const UserModel(
        id: 'adm_demo_1',
        name: 'Usman Ahmad',
        email: 'admin@studymate.edu',
        role: AppConstants.roleAdmin,
        department: 'Administration',
      ),
    ]);

    _courses.addAll([
      const CourseModel(
        id: 'crs_demo_1',
        courseName: 'Demo Workspace Course I',
        courseCode: 'DEMO-101',
        description:
            'Sample frontend workspace course. Replace or supplement after prospectus import.',
        teacherId: 'tea_demo_1',
        teacherName: 'Dr. Ayesha Tariq',
        department: 'Computer Software Engineering',
        semester: 3,
        enrolledStudentIds: ['stu_demo_1', 'stu_demo_2'],
      ),
      const CourseModel(
        id: 'crs_demo_2',
        courseName: 'Demo Workspace Course II',
        courseCode: 'DEMO-202',
        description:
            'Sample laboratory & studio course for demonstrating StudyMate UI flows.',
        teacherId: 'tea_demo_1',
        teacherName: 'Dr. Ayesha Tariq',
        department: 'Computer Software Engineering',
        semester: 3,
        enrolledStudentIds: ['stu_demo_1'],
      ),
    ]);

    _assignments.addAll([
      AssignmentModel(
        id: 'asn_demo_1',
        title: 'Demo Lab Report 1',
        description:
            'Prepare a brief structured walkthrough showing how you test your solution.',
        courseId: 'crs_demo_1',
        courseName: 'Demo Workspace Course I',
        dueDate: now.add(const Duration(days: 3)),
        teacherId: 'tea_demo_1',
        department: 'Computer Software Engineering',
        semester: 3,
        section: 'A',
        createdAt: now.subtract(const Duration(days: 2)),
      ),
      AssignmentModel(
        id: 'asn_demo_2',
        title: 'Demo Case Study Review',
        description: 'Summarize the core requirements and architectural notes.',
        courseId: 'crs_demo_2',
        courseName: 'Demo Workspace Course II',
        dueDate: now.subtract(const Duration(days: 1)),
        teacherId: 'tea_demo_1',
        department: 'Computer Software Engineering',
        semester: 3,
        section: 'A',
        createdAt: now.subtract(const Duration(days: 6)),
      ),
    ]);

    _submissions.add(
      AssignmentSubmissionModel(
        id: 'sub_demo_1',
        assignmentId: 'asn_demo_2',
        studentId: 'stu_demo_1',
        studentName: 'Ali Khan',
        submissionText: 'Completed case study draft attached for review.',
        fileName: 'case_study_review.pdf',
        submittedAt: now.subtract(const Duration(days: 2)),
        marks: 92,
        feedback: 'Clear organization and thorough summary.',
      ),
    );

    _quizzes.add(
      QuizModel(
        id: 'qz_demo_1',
        title: 'Demo Diagnostic Quiz',
        courseId: 'crs_demo_1',
        courseName: 'Demo Workspace Course I',
        date: now.subtract(const Duration(hours: 1)),
        durationMinutes: 10,
        teacherId: 'tea_demo_1',
        createdAt: now.subtract(const Duration(days: 1)),
        questions: const [
          QuizQuestionModel(
            question: 'Which data structure operates on FIFO order?',
            options: ['Stack', 'Queue', 'Tree', 'Graph'],
            correctIndex: 1,
          ),
          QuizQuestionModel(
            question: 'Which Flutter widget helps share centralized styling?',
            options: ['ThemeData', 'Scaffold', 'Container', 'ListView'],
            correctIndex: 0,
          ),
        ],
      ),
    );

    _notes.add(
      NoteItemModel(
        id: 'note_demo_1',
        title: 'Week 1 Study Guide (Sample)',
        content:
            'Overview notes prepared for Section A students. Teachers can attach PDFs up to 3 MB.',
        courseId: 'crs_demo_1',
        courseName: 'Demo Workspace Course I',
        department: 'Computer Software Engineering',
        semester: 3,
        section: 'A',
        teacherId: 'tea_demo_1',
        teacherName: 'Dr. Ayesha Tariq',
        createdAt: now.subtract(const Duration(days: 1)),
      ),
    );

    _classes.addAll([
      ClassSessionModel(
        id: 'cls_demo_1',
        courseId: 'crs_demo_1',
        subject: 'Demo Workspace Course I',
        teacher: 'Dr. Ayesha Tariq',
        teacherId: 'tea_demo_1',
        room: '204',
        department: 'Computer Software Engineering',
        semester: 3,
        section: 'A',
        startAt: todayMorning,
        endAt: todayMorning.add(const Duration(hours: 1)),
      ),
      ClassSessionModel(
        id: 'cls_demo_2',
        courseId: 'crs_demo_2',
        subject: 'Demo Workspace Course II',
        teacher: 'Dr. Ayesha Tariq',
        teacherId: 'tea_demo_1',
        room: 'Lab 2',
        department: 'Computer Software Engineering',
        semester: 3,
        section: 'A',
        startAt: todayAfternoon,
        endAt: todayAfternoon.add(const Duration(hours: 1, minutes: 30)),
      ),
    ]);

    _attendanceRecords.addAll([
      AttendanceRecordModel(
        id: 'att_demo_1',
        studentId: 'stu_demo_1',
        studentName: 'Ali Khan',
        department: 'Computer Software Engineering',
        semester: 3,
        section: 'A',
        courseId: 'crs_demo_1',
        courseName: 'Demo Workspace Course I',
        teacherId: 'tea_demo_1',
        date:
            '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}',
        timestamp: now.subtract(const Duration(days: 1)),
        status: 'present',
      ),
      AttendanceRecordModel(
        id: 'att_demo_2',
        studentId: 'stu_demo_1',
        studentName: 'Ali Khan',
        department: 'Computer Software Engineering',
        semester: 3,
        section: 'A',
        courseId: 'crs_demo_2',
        courseName: 'Demo Workspace Course II',
        teacherId: 'tea_demo_1',
        date:
            '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}',
        timestamp: now.subtract(const Duration(days: 2)),
        status: 'late',
      ),
    ]);

    _markSheets.add(
      MarkSheetModel(
        id: 'mrk_demo_1',
        courseId: 'crs_demo_1',
        courseName: 'Demo Workspace Course I',
        type: 'Quiz',
        title: 'Quiz 1',
        totalMarks: 20,
        department: 'Computer Software Engineering',
        semester: 3,
        section: 'A',
        teacherId: 'tea_demo_1',
        updatedAt: now.subtract(const Duration(days: 1)),
        records: const {
          'stu_demo_1': MarkStudentRecord(obtained: 18, studentName: 'Ali Khan'),
          'stu_demo_2': MarkStudentRecord(
            obtained: 16,
            studentName: 'Sara Ahmed',
          ),
        },
      ),
    );

    _notifications.addAll([
      AppNotificationModel(
        id: 'notif_demo_1',
        userId: 'stu_demo_1',
        title: 'New Assignment: Demo Lab Report 1',
        message: 'Demo Workspace Course I — Check due date in Assignments.',
        type: 'assignment',
        relatedId: 'asn_demo_1',
        createdAt: now.subtract(const Duration(hours: 3)),
      ),
      AppNotificationModel(
        id: 'notif_demo_2',
        userId: 'stu_demo_1',
        title: 'Marks Published: Demo Workspace Course I',
        message: 'Your marks for Quiz 1 have been published: 18/20.',
        type: 'mark',
        relatedId: 'mrk_demo_1',
        isRead: true,
        createdAt: now.subtract(const Duration(days: 1)),
      ),
    ]);
  }

  // ---------------------------------------------------------------------------
  // Authentication (Frontend Demo + Local Session)
  // ---------------------------------------------------------------------------

  /// Activates a Supabase-authenticated identity and clears seeded demo data.
  /// Academic records remain unavailable until their screens are connected to
  /// Supabase; never mix a real user's session with demo records.
  void setAuthenticatedUser(UserModel user) {
    _users
      ..clear()
      ..add(user);
    _courses.clear();
    _assignments.clear();
    _submissions.clear();
    _quizzes.clear();
    _quizResults.clear();
    _notes.clear();
    _classes.clear();
    _attendanceRecords.clear();
    _markSheets.clear();
    _notifications.clear();
    _currentUser = user;
    notifyListeners();
  }

  UserModel loginAsDemoStudent() {
    _currentUser = _users.firstWhere((u) => u.isStudent);
    notifyListeners();
    return _currentUser!;
  }

  UserModel loginAsDemoTeacher() {
    _currentUser = _users.firstWhere((u) => u.isTeacher);
    notifyListeners();
    return _currentUser!;
  }

  UserModel loginAsDemoAdmin() {
    _currentUser = _users.firstWhere((u) => u.isAdmin);
    notifyListeners();
    return _currentUser!;
  }

  UserModel? loginWithCredentials(String email, String password) {
    final normalizedEmail = email.trim().toLowerCase();
    for (final user in _users) {
      if (user.email.toLowerCase() == normalizedEmail &&
          user.password == password) {
        _currentUser = user;
        notifyListeners();
        return user;
      }
    }
    return null;
  }

  UserModel registerUser({
    required String name,
    required String email,
    required String password,
    required String role,
    required String department,
    int? semester,
    String? section,
    String? subject,
  }) {
    final normalizedEmail = email.trim().toLowerCase();
    final exists =
        _users.any((u) => u.email.toLowerCase() == normalizedEmail);
    if (exists) {
      throw ArgumentError('This email is already registered. Try logging in.');
    }

    final user = UserModel(
      id: _nextId('usr'),
      name: name.trim(),
      email: normalizedEmail,
      password: password,
      role: role,
      department: department,
      semester: semester,
      section: section,
      subject: subject,
    );
    _users.add(user);
    _currentUser = user;
    notifyListeners();
    return user;
  }

  void updateCurrentUser({
    String? name,
    String? department,
    int? semester,
    String? section,
    String? subject,
    Uint8List? photoBytes,
    bool clearPhoto = false,
  }) {
    final active = _currentUser;
    if (active == null) return;

    final updated = active.copyWith(
      name: name,
      department: department,
      semester: semester,
      section: section,
      subject: subject,
      photoBytes: photoBytes,
      clearPhoto: clearPhoto,
    );
    _currentUser = updated;
    final idx = _users.indexWhere((u) => u.id == active.id);
    if (idx != -1) _users[idx] = updated;
    notifyListeners();
  }

  void logout() {
    _currentUser = null;
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Admin User Management
  // ---------------------------------------------------------------------------

  void addUser(UserModel user) {
    final normalizedEmail = user.email.trim().toLowerCase();
    if (_users.any((u) => u.email.toLowerCase() == normalizedEmail)) {
      throw ArgumentError('A user with this email already exists.');
    }
    _users.add(user.copyWith(email: normalizedEmail));
    notifyListeners();
  }

  void updateUser(UserModel updated) {
    final idx = _users.indexWhere((u) => u.id == updated.id);
    if (idx == -1) return;

    final normalizedEmail = updated.email.trim().toLowerCase();
    final conflict = _users.any(
      (u) => u.id != updated.id && u.email.toLowerCase() == normalizedEmail,
    );
    if (conflict) {
      throw ArgumentError('Another user already uses that email.');
    }

    _users[idx] = updated.copyWith(email: normalizedEmail);
    if (_currentUser?.id == updated.id) {
      _currentUser = _users[idx];
    }
    notifyListeners();
  }

  void deleteUser(String userId) {
    if (_currentUser?.id == userId) {
      throw StateError('You cannot delete the currently signed-in account.');
    }
    _users.removeWhere((u) => u.id == userId);
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Courses & Enrollments
  // ---------------------------------------------------------------------------

  CourseModel? getCourseById(String courseId) {
    for (final c in _courses) {
      if (c.id == courseId) return c;
    }
    return null;
  }

  List<CourseModel> coursesForTeacher(String teacherId) {
    return _courses
        .where((c) => c.teacherId.isEmpty || c.teacherId == teacherId)
        .toList(growable: false);
  }

  void addCourse({
    required String courseName,
    required String courseCode,
    required String description,
    required String teacherId,
    required String teacherName,
    String? department,
    int? semester,
  }) {
    _courses.add(
      CourseModel(
        id: _nextId('crs'),
        courseName: courseName,
        courseCode: courseCode,
        description: description,
        teacherId: teacherId,
        teacherName: teacherName,
        department: department,
        semester: semester,
      ),
    );
    notifyListeners();
  }

  void updateCourse(CourseModel updated) {
    final idx = _courses.indexWhere((c) => c.id == updated.id);
    if (idx != -1) {
      _courses[idx] = updated;
      notifyListeners();
    }
  }

  void deleteCourse(String courseId) {
    _courses.removeWhere((c) => c.id == courseId);
    notifyListeners();
  }

  bool toggleEnrollment(String courseId, String studentId) {
    final idx = _courses.indexWhere((c) => c.id == courseId);
    if (idx == -1) return false;

    final course = _courses[idx];
    final enrolled = List<String>.from(course.enrolledStudentIds);
    final isNowEnrolled = !enrolled.contains(studentId);
    if (isNowEnrolled) {
      enrolled.add(studentId);
    } else {
      enrolled.remove(studentId);
    }
    _courses[idx] = course.copyWith(enrolledStudentIds: enrolled);
    notifyListeners();
    return isNowEnrolled;
  }

  // ---------------------------------------------------------------------------
  // Assignments & Submissions
  // ---------------------------------------------------------------------------

  int addAssignment({
    required String title,
    required String description,
    required String courseId,
    required String courseName,
    required DateTime dueDate,
    required String teacherId,
    required String department,
    required int semester,
    required String section,
  }) {
    final assignment = AssignmentModel(
      id: _nextId('asn'),
      title: title,
      description: description,
      courseId: courseId,
      courseName: courseName,
      dueDate: dueDate,
      teacherId: teacherId,
      department: department,
      semester: semester,
      section: section,
      createdAt: DateTime.now(),
    );
    _assignments.add(assignment);

    final sent = broadcastToAudience(
      department: department,
      semester: semester.toString(),
      section: section,
      title: 'New Assignment: $title',
      message: '$courseName — New assignment posted.',
      type: 'assignment',
      relatedId: assignment.id,
    );
    notifyListeners();
    return sent;
  }

  void deleteAssignment(String assignmentId) {
    _assignments.removeWhere((a) => a.id == assignmentId);
    _submissions.removeWhere((s) => s.assignmentId == assignmentId);
    notifyListeners();
  }

  AssignmentSubmissionModel? getSubmission(String assignmentId, String studentId) {
    for (final s in _submissions) {
      if (s.assignmentId == assignmentId && s.studentId == studentId) {
        return s;
      }
    }
    return null;
  }

  List<AssignmentSubmissionModel> submissionsForAssignment(String assignmentId) {
    return _submissions
        .where((s) => s.assignmentId == assignmentId)
        .toList(growable: false);
  }

  void submitAssignment({
    required AssignmentModel assignment,
    required UserModel student,
    required String submissionText,
    String? fileName,
  }) {
    final idx = _submissions.indexWhere(
      (s) => s.assignmentId == assignment.id && s.studentId == student.id,
    );

    if (idx != -1) {
      _submissions[idx] = _submissions[idx].copyWith(
        submissionText: submissionText,
        fileName: fileName,
        submittedAt: DateTime.now(),
      );
    } else {
      _submissions.add(
        AssignmentSubmissionModel(
          id: _nextId('sub'),
          assignmentId: assignment.id,
          studentId: student.id,
          studentName: student.name,
          submissionText: submissionText,
          fileName: fileName,
          submittedAt: DateTime.now(),
        ),
      );
    }

    if (assignment.teacherId.isNotEmpty) {
      sendNotification(
        userId: assignment.teacherId,
        title: 'New Assignment Submission',
        message: '${student.name} submitted assignment: ${assignment.title}',
        type: 'assignment',
        relatedId: assignment.id,
      );
    }
    notifyListeners();
  }

  void gradeSubmission({
    required String submissionId,
    required String assignmentTitle,
    required num marks,
    required String feedback,
  }) {
    final idx = _submissions.indexWhere((s) => s.id == submissionId);
    if (idx == -1) return;

    final updated = _submissions[idx].copyWith(
      marks: marks,
      feedback: feedback,
    );
    _submissions[idx] = updated;

    sendNotification(
      userId: updated.studentId,
      title: 'Assignment Graded',
      message:
          'Your submission for $assignmentTitle has been graded: $marks marks.',
      type: 'mark',
      relatedId: submissionId,
    );
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Quizzes & Results
  // ---------------------------------------------------------------------------

  void addQuiz({
    required String title,
    required String courseId,
    required String courseName,
    required DateTime date,
    required int durationMinutes,
    required String teacherId,
    required List<QuizQuestionModel> questions,
  }) {
    final quiz = QuizModel(
      id: _nextId('qz'),
      title: title,
      courseId: courseId,
      courseName: courseName,
      date: date,
      durationMinutes: durationMinutes,
      teacherId: teacherId,
      createdAt: DateTime.now(),
      questions: questions,
    );
    _quizzes.add(quiz);

    broadcastToAudience(
      department: '',
      semester: '',
      title: 'New Quiz: $title',
      message: 'A new quiz has been posted for $courseName.',
      type: 'quiz',
      relatedId: quiz.id,
    );
    notifyListeners();
  }

  void deleteQuiz(String quizId) {
    _quizzes.removeWhere((q) => q.id == quizId);
    _quizResults.removeWhere((r) => r.quizId == quizId);
    notifyListeners();
  }

  QuizResultModel? getQuizResult(String quizId, String studentId) {
    for (final r in _quizResults) {
      if (r.quizId == quizId && r.studentId == studentId) return r;
    }
    return null;
  }

  int submissionCountForQuiz(String quizId) =>
      _quizResults.where((r) => r.quizId == quizId).length;

  void submitQuizResult({
    required String quizId,
    required String studentId,
    required int score,
    required int total,
  }) {
    _quizResults.removeWhere(
      (r) => r.quizId == quizId && r.studentId == studentId,
    );
    _quizResults.add(
      QuizResultModel(
        quizId: quizId,
        studentId: studentId,
        score: score,
        total: total,
        submittedAt: DateTime.now(),
      ),
    );
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Notes / Study Materials
  // ---------------------------------------------------------------------------

  void addNote({
    required String title,
    required String content,
    required String courseId,
    required String courseName,
    required String department,
    required int semester,
    required String section,
    required String teacherId,
    required String teacherName,
    String? fileName,
    Uint8List? fileBytes,
  }) {
    final note = NoteItemModel(
      id: _nextId('note'),
      title: title,
      content: content,
      courseId: courseId,
      courseName: courseName,
      department: department,
      semester: semester,
      section: section,
      teacherId: teacherId,
      teacherName: teacherName,
      createdAt: DateTime.now(),
      fileName: fileName,
      fileBytes: fileBytes,
      fileSize: fileBytes?.length,
    );
    _notes.add(note);

    broadcastToAudience(
      department: department,
      semester: semester.toString(),
      section: section,
      title: 'New Study Notes: $title',
      message: 'New notes published for $courseName.',
      type: 'note',
      relatedId: note.id,
    );
    notifyListeners();
  }

  void deleteNote(String noteId) {
    _notes.removeWhere((n) => n.id == noteId);
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Timetable / Classes
  // ---------------------------------------------------------------------------

  void addClassSessions(List<ClassSessionModel> sessions) {
    _classes.addAll(sessions);
    if (sessions.isNotEmpty) {
      final first = sessions.first;
      broadcastToAudience(
        department: first.department,
        semester: first.semester.toString(),
        section: first.section,
        title: 'New Class Scheduled: ${first.subject}',
        message: 'A new class session has been scheduled in room ${first.room}.',
        type: 'class',
      );
    }
    notifyListeners();
  }

  void deleteClassSession(String classId) {
    _classes.removeWhere((c) => c.id == classId);
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Attendance
  // ---------------------------------------------------------------------------

  void saveAttendanceBatch(List<AttendanceRecordModel> records) {
    for (final rec in records) {
      _attendanceRecords.removeWhere((existing) => existing.id == rec.id);
      _attendanceRecords.add(rec);
    }
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Marks
  // ---------------------------------------------------------------------------

  MarkSheetModel? getMarkSheet(String sheetId) {
    for (final sheet in _markSheets) {
      if (sheet.id == sheetId) return sheet;
    }
    return null;
  }

  void saveMarkSheet(MarkSheetModel sheet) {
    _markSheets.removeWhere((s) => s.id == sheet.id);
    _markSheets.add(sheet);

    for (final entry in sheet.records.entries) {
      sendNotification(
        userId: entry.key,
        title: 'Marks Published: ${sheet.courseName}',
        message:
            'Your marks for ${sheet.type} have been published: ${entry.value.obtained}/${sheet.totalMarks}.',
        type: 'mark',
        relatedId: sheet.id,
      );
    }
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Notifications
  // ---------------------------------------------------------------------------

  List<AppNotificationModel> notificationsForUser(String userId) {
    final list = _notifications
        .where((n) => n.userId == userId)
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  void sendNotification({
    required String userId,
    required String title,
    required String message,
    required String type,
    String? relatedId,
  }) {
    _notifications.add(
      AppNotificationModel(
        id: _nextId('notif'),
        userId: userId,
        title: title,
        message: message,
        type: type,
        relatedId: relatedId,
        createdAt: DateTime.now(),
      ),
    );
    notifyListeners();
  }

  int broadcastToAudience({
    required String department,
    required String semester,
    String? section,
    required String title,
    required String message,
    required String type,
    String? relatedId,
  }) {
    var sent = 0;
    for (final student in students) {
      final dept = (student.department ?? '').trim();
      final sem = (student.semester?.toString() ?? '').trim();
      final sec = (student.section ?? '').trim().toUpperCase();

      if (department.trim().isNotEmpty &&
          dept.isNotEmpty &&
          dept != department.trim()) {
        continue;
      }
      if (semester.trim().isNotEmpty &&
          sem.isNotEmpty &&
          sem != semester.trim()) {
        continue;
      }
      if (section != null &&
          section.trim().isNotEmpty &&
          sec.isNotEmpty &&
          sec != section.trim().toUpperCase()) {
        continue;
      }

      _notifications.add(
        AppNotificationModel(
          id: '${_nextId('notif')}_$sent',
          userId: student.id,
          title: title,
          message: message,
          type: type,
          relatedId: relatedId,
          createdAt: DateTime.now(),
        ),
      );
      sent++;
    }
    if (sent > 0) notifyListeners();
    return sent;
  }

  void markNotificationRead(String notificationId) {
    final idx = _notifications.indexWhere((n) => n.id == notificationId);
    if (idx != -1 && !_notifications[idx].isRead) {
      _notifications[idx] = _notifications[idx].copyWith(isRead: true);
      notifyListeners();
    }
  }

  void markAllNotificationsRead(String userId) {
    var changed = false;
    for (var i = 0; i < _notifications.length; i++) {
      if (_notifications[i].userId == userId && !_notifications[i].isRead) {
        _notifications[i] = _notifications[i].copyWith(isRead: true);
        changed = true;
      }
    }
    if (changed) notifyListeners();
  }
}

