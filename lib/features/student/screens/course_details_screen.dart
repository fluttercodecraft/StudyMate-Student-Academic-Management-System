import 'package:flutter/material.dart';
import 'package:study_mate/core/services/supabase_auth_compat.dart';
import 'package:study_mate/core/services/supabase_database.dart';
import 'package:study_mate/core/services/supabase_service.dart';
import 'package:study_mate/features/student/screens/assignments_screen.dart';
import 'package:study_mate/features/student/screens/notes_screen.dart';
import 'package:study_mate/features/student/screens/quizzes_screen.dart';
import 'package:study_mate/core/theme/app_colors.dart';

class CourseDetailsScreen extends StatefulWidget {
  final String courseId;

  const CourseDetailsScreen({super.key, required this.courseId});

  @override
  State<CourseDetailsScreen> createState() => _CourseDetailsScreenState();
}

class _CourseDetailsScreenState extends State<CourseDetailsScreen> {
  static const Color primary = AppColors.primary;
  static const Color primaryDark = AppColors.primaryDark;
  static const Color background = AppColors.background;
  static const Color textDark = AppColors.textPrimary;
  static const Color textGrey = AppColors.textSecondary;
  static const Color green = AppColors.success;

  bool _isEnrolled = false;
  bool _enrolling = false;

  @override
  void initState() {
    super.initState();
    _checkEnrollment();
  }

  Future<void> _checkEnrollment() async {
    final user = SupabaseAuthCompat.instance.currentUser;
    if (user == null) return;

    try {
      final rows = await SupabaseService.client
          .from('enrollments')
          .select()
          .or('courseId.eq.${widget.courseId},course_id.eq.${widget.courseId}')
          .or('studentId.eq.${user.uid},student_id.eq.${user.uid}');

      if (mounted) {
        setState(() {
          _isEnrolled = rows.isNotEmpty;
        });
      }
    } catch (_) {}
  }

  Future<void> _toggleEnrollment(String courseName) async {
    final user = SupabaseAuthCompat.instance.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please log in again.')),
      );
      return;
    }

    setState(() => _enrolling = true);

    try {
      if (_isEnrolled) {
        // Unenroll
        await SupabaseService.client
            .from('enrollments')
            .delete()
            .or('courseId.eq.${widget.courseId},course_id.eq.${widget.courseId}')
            .or('studentId.eq.${user.uid},student_id.eq.${user.uid}');

        if (mounted) {
          setState(() {
            _isEnrolled = false;
            _enrolling = false;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Unenrolled from $courseName.')),
          );
        }
      } else {
        // Enroll
        final enrollmentId = 'enr_${widget.courseId}_${user.uid}';
        await SupabaseService.client.from('enrollments').upsert({
          'id': enrollmentId,
          'courseId': widget.courseId,
          'course_id': widget.courseId,
          'studentId': user.uid,
          'student_id': user.uid,
          'enrolledAt': DateTime.now().toIso8601String(),
          'enrolled_at': DateTime.now().toIso8601String(),
        });

        if (mounted) {
          setState(() {
            _isEnrolled = true;
            _enrolling = false;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              backgroundColor: green,
              content: Text('Enrolled in $courseName successfully!'),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _enrolling = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Enrollment action failed: $e')),
        );
      }
    }
  }

  BoxDecoration _card() => BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(18),
    boxShadow: const [
      BoxShadow(
        color: AppColors.cardShadow,
        blurRadius: 14,
        offset: Offset(0, 5),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final ref = SupabaseDatabase.instance.ref('courses/${widget.courseId}');

    return Scaffold(
      backgroundColor: background,
      body: StreamBuilder<DatabaseEvent>(
        stream: ref.onValue,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: primary),
            );
          }

          if (snapshot.hasError) {
            return _message(context, 'Unable to load course.\n${snapshot.error}');
          }

          final value = snapshot.data?.snapshot.value;
          if (value is! Map) {
            return _message(context, 'This course no longer exists.');
          }

          final course = Map<String, dynamic>.from(value);
          final name = (course['courseName'] ?? 'Unnamed Course').toString();
          final code = (course['courseCode'] ?? 'No Code').toString();
          final description =
          (course['description'] ?? 'No description available.').toString();
          final teacher = (course['teacherName'] ?? 'Teacher').toString();

          return SingleChildScrollView(
            child: Column(
              children: [
                _header(context, name, code),
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 20, 18, 30),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Enrollment Card
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: _card(),
                        child: Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: _isEnrolled ? AppColors.successLight : AppColors.primaryLight,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                _isEnrolled ? Icons.verified_rounded : Icons.school_rounded,
                                color: _isEnrolled ? green : primary,
                                size: 24,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _isEnrolled ? 'Currently Enrolled' : 'Not Enrolled',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                      color: _isEnrolled ? green : textDark,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    _isEnrolled
                                        ? 'You have access to all course materials'
                                        : 'Enroll to access all materials & tasks',
                                    style: const TextStyle(color: textGrey, fontSize: 11),
                                  ),
                                ],
                              ),
                            ),
                            ElevatedButton(
                              onPressed: _enrolling ? null : () => _toggleEnrollment(name),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: _isEnrolled ? AppColors.error : primary,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: _enrolling
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : Text(
                                      _isEnrolled ? 'Unenroll' : 'Enroll',
                                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                                    ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),

                      _title('About this course'),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: _card(),
                        child: Text(
                          description,
                          style: const TextStyle(
                            color: textGrey,
                            fontSize: 13.5,
                            height: 1.6,
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      _title('Instructor'),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: _card(),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 24,
                              backgroundColor: AppColors.primaryLight,
                              child: Text(
                                teacher.isEmpty
                                    ? 'T'
                                    : teacher[0].toUpperCase(),
                                style: const TextStyle(
                                  color: primary,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 18,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    teacher,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14.5,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  const Text(
                                    'Course Teacher',
                                    style: TextStyle(
                                      color: textGrey,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      _title('Course Content'),
                      Row(
                        children: [
                          Expanded(
                            child: _contentTile(
                              context: context,
                              icon: Icons.assignment_rounded,
                              label: 'Assignments',
                              color: AppColors.warning,
                              bg: AppColors.warningLight,
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const AssignmentsScreen(),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _contentTile(
                              context: context,
                              icon: Icons.quiz_rounded,
                              label: 'Quizzes',
                              color: AppColors.purple,
                              bg: AppColors.purpleLight,
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const QuizzesScreen(),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _contentTile(
                              context: context,
                              icon: Icons.folder_rounded,
                              label: 'Materials',
                              color: AppColors.success,
                              bg: AppColors.successLight,
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const NotesScreen(),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _header(BuildContext context, String name, String code) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        12,
        MediaQuery.of(context).padding.top + 8,
        20,
        28,
      ),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [primary, primaryDark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(30)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(
              Icons.arrow_back_ios_new_rounded,
              color: Colors.white,
              size: 20,
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(left: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(17),
                  ),
                  child: const Icon(
                    Icons.menu_book_rounded,
                    color: Colors.white,
                    size: 30,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  name,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    code,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _title(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 18,
            decoration: BoxDecoration(
              color: primary,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            text,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: textDark,
            ),
          ),
        ],
      ),
    );
  }

  Widget _contentTile({
    required BuildContext context,
    required IconData icon,
    required String label,
    required Color color,
    required Color bg,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: _card(),
          child: Column(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Icon(icon, color: color, size: 25),
              ),
              const SizedBox(height: 8),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: textDark,
                ),
              ),
              const SizedBox(height: 2),
              const Text(
                'Open',
                style: TextStyle(color: primary, fontSize: 10, fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _message(BuildContext context, String text) {
    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.arrow_back_ios_new_rounded),
          ),
          Expanded(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  text,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: textGrey),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
