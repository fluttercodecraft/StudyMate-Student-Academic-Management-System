import 'package:study_mate/core/services/supabase_auth_compat.dart';
import 'package:study_mate/core/services/supabase_database.dart';
import 'package:flutter/material.dart';
import 'package:study_mate/features/auth/screens/login_screen.dart';
import 'package:study_mate/features/student/screens/assignments_screen.dart';
import 'package:study_mate/features/student/screens/attendance_screen.dart';
import 'package:study_mate/features/student/screens/marks_screen.dart';
import 'package:study_mate/features/student/screens/notifications_screen.dart';
import 'package:study_mate/features/student/screens/quizzes_screen.dart';
import 'package:study_mate/features/student/screens/timetable_screen.dart';
import 'package:study_mate/features/student/screens/courses_screen.dart';
import 'package:study_mate/core/widgets/academic_picker.dart';

class StudentDashboardScreen extends StatelessWidget {
  const StudentDashboardScreen({super.key});

  static const Color primary = Color(0xFF1355D6);
  static const Color primaryDark = Color(0xFF0B3A9E);
  static const Color background = Color(0xFFF4F6FB);
  static const Color textDark = Color(0xFF1F2937);
  static const Color textGrey = Color(0xFF6B7280);

  String _firstLetter(String name) {
    final value = name.trim();
    return value.isEmpty ? 'S' : value[0].toUpperCase();
  }

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  DateTime? _toDate(dynamic value) {
    if (value is int) {
      return DateTime.fromMillisecondsSinceEpoch(value);
    }
    if (value is double) {
      return DateTime.fromMillisecondsSinceEpoch(value.toInt());
    }
    return null;
  }

  Stream<List<Map<String, dynamic>>> _list(String node) {
    return SupabaseDatabase.instance.ref(node).onValue.map((event) {
      final value = event.snapshot.value;
      final output = <Map<String, dynamic>>[];

      if (value is Map) {
        value.forEach((key, item) {
          if (item is Map) {
            output.add(Map<String, dynamic>.from(item));
          }
        });
      }

      return output;
    });
  }

  String _formatDate(DateTime date) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];

    return '${date.day} ${months[date.month - 1]}';
  }

  List<Map<String, dynamic>> _sorted(
    List<Map<String, dynamic>> items,
    String field, {
    DateTime? from,
    DateTime? to,
    bool upcomingOnly = false,
    int limit = 10,
  }) {
    final now = DateTime.now();

    final filtered = items.where((item) {
      final date = _toDate(item[field]);

      if (from != null && to != null) {
        return date != null && !date.isBefore(from) && date.isBefore(to);
      }

      if (upcomingOnly) {
        return date == null || !date.isBefore(now);
      }

      return true;
    }).toList();

    filtered.sort((a, b) {
      final first = _toDate(a[field]);
      final second = _toDate(b[field]);

      if (first == null && second == null) return 0;
      if (first == null) return 1;
      if (second == null) return -1;

      return first.compareTo(second);
    });

    return filtered.take(limit).toList();
  }

  BoxDecoration _card() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      boxShadow: const [
        BoxShadow(
          color: Color(0x0F1355D6),
          blurRadius: 14,
          offset: Offset(0, 5),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = SupabaseAuthCompat.instance.currentUser;

    if (user == null) {
      return const Scaffold(body: Center(child: Text('Please log in again.')));
    }

    return StreamBuilder<DatabaseEvent>(
      stream: SupabaseDatabase.instance.ref('users/${user.uid}').onValue,
      builder: (context, snapshot) {
        final raw = snapshot.data?.snapshot.value;

        final data = raw is Map
            ? Map<String, dynamic>.from(raw)
            : <String, dynamic>{};

        final name = (data['name'] ?? user.displayName ?? 'Student').toString();
        final email = (data['email'] ?? user.email ?? 'No email').toString();
        final photoUrl = (data['profileImageUrl'] ?? '').toString();

        return Scaffold(
          backgroundColor: background,
          body: RefreshIndicator(
            color: primary,
            onRefresh: () async {
              await SupabaseDatabase.instance.ref('users/${user.uid}').get();
            },
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: Column(
                children: [
                  _header(context, user.uid, name, photoUrl, data),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 22, 18, 30),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (!hasAcademicProfile(data)) ...[
                          _academicCard(context, user.uid),
                          const SizedBox(height: 22),
                        ] else ...[
                          _academicChip(data),
                          const SizedBox(height: 18),
                        ],
                        _sectionTitle('Study Tools'),
                        _studyTools(context, data),
                        const SizedBox(height: 26),
                        _sectionTitle("Today's Classes"),
                        _todayClasses(user.uid, data),
                        const SizedBox(height: 26),
                        _sectionTitle('Upcoming Assignments'),
                        _assignments(user.uid, data),
                        const SizedBox(height: 26),
                        _sectionTitle('Quizzes'),
                        _quizzes(user.uid, data),
                        const SizedBox(height: 26),
                        _accountCard(context, name, email, photoUrl),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _header(
    BuildContext context,
    String uid,
    String name,
    String photoUrl,
    Map<String, dynamic> profileData,
  ) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        20,
        MediaQuery.of(context).padding.top + 16,
        20,
        24,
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
          Row(
            children: [
              GestureDetector(
                onTap: () => Navigator.pushNamed(context, '/studentProfile'),
                child: Container(
                  padding: const EdgeInsets.all(2.5),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  child: CircleAvatar(
                    radius: 24,
                    backgroundColor: const Color(0xFFE8EFFF),
                    backgroundImage: photoUrl.isNotEmpty
                        ? NetworkImage(photoUrl)
                        : null,
                    child: photoUrl.isEmpty
                        ? Text(
                            _firstLetter(name),
                            style: const TextStyle(
                              color: primary,
                              fontWeight: FontWeight.bold,
                              fontSize: 18,
                            ),
                          )
                        : null,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _greeting(),
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              Material(
                color: Colors.white24,
                shape: const CircleBorder(),
                child: IconButton(
                  tooltip: 'Notifications',
                  onPressed: () => _showNotifications(context, profileData),
                  icon: const Icon(
                    Icons.notifications_none_rounded,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Material(
                color: Colors.white24,
                shape: const CircleBorder(),
                child: IconButton(
                  tooltip: 'Log out',
                  onPressed: () async {
                    await SupabaseAuthCompat.instance.signOut();

                    if (!context.mounted) return;

                    Navigator.pushAndRemoveUntil(
                      context,
                      MaterialPageRoute(builder: (_) => LoginScreen()),
                      (route) => false,
                    );
                  },
                  icon: const Icon(Icons.logout, color: Colors.white),
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          const Text(
            'Stay organized and\nkeep learning 🚀',
            style: TextStyle(
              color: Colors.white,
              fontSize: 22,
              height: 1.3,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 20),
          _stats(uid),
        ],
      ),
    );
  }

  Widget _stats(String uid) {
    return Row(
      children: [
        Expanded(
          child: StreamBuilder<DatabaseEvent>(
            stream: SupabaseDatabase.instance.ref('courses').onValue,
            builder: (context, snapshot) {
              final value = snapshot.data?.snapshot.value;
              final count = value is Map ? value.length : 0;

              return _statCard(Icons.menu_book_rounded, '$count', 'Courses');
            },
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _rtdbStat(
            'assignments',
            Icons.assignment_rounded,
            'Assignments',
          ),
        ),
        const SizedBox(width: 10),
        Expanded(child: _rtdbStat('quizzes', Icons.quiz_rounded, 'Quizzes')),
      ],
    );
  }

  Widget _rtdbStat(String node, IconData icon, String label) {
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: _list(node),
      builder: (context, snapshot) {
        return _statCard(icon, '${snapshot.data?.length ?? 0}', label);
      },
    );
  }

  Widget _statCard(IconData icon, String number, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white24),
      ),
      child: Column(
        children: [
          Icon(icon, color: Colors.white, size: 22),
          const SizedBox(height: 6),
          Text(
            number,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            label,
            style: const TextStyle(color: Colors.white70, fontSize: 11),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String title) {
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
            title,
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

  Widget _studyTools(BuildContext context, Map<String, dynamic> profile) {
    final tools = <_Tool>[
      _Tool(
        Icons.menu_book_rounded,
        'Courses',
        const Color(0xFF1355D6),
        const Color(0xFFE8EFFF),
        () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const CoursesScreen()),
          );
        },
      ),
      _Tool(
        Icons.assignment_rounded,
        'Assignments',
        const Color(0xFFF59E0B),
        const Color(0xFFFEF3C7),
        () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AssignmentsScreen()),
          );
        },
      ),
      _Tool(
        Icons.quiz_rounded,
        'Quizzes',
        const Color(0xFF8B5CF6),
        const Color(0xFFEDE9FE),
        () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const QuizzesScreen()),
          );
        },
      ),
      _Tool(
        Icons.fact_check_rounded,
        'Attendance',
        const Color(0xFF10B981),
        const Color(0xFFD1FAE5),
        () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AttendanceScreen()),
          );
        },
      ),
      _Tool(
        Icons.bar_chart_rounded,
        'Marks',
        const Color(0xFFEF4444),
        const Color(0xFFFEE2E2),
        () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const MarksScreen()),
          );
        },
      ),
      _Tool(
        Icons.calendar_month_rounded,
        'Timetable',
        const Color(0xFF0EA5E9),
        const Color(0xFFE0F2FE),
        () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => TimetableScreen(profile: profile),
            ),
          );
        },
      ),
      _Tool(
        Icons.sticky_note_2_rounded,
        'Notes',
        const Color(0xFFEC4899),
        const Color(0xFFFCE7F3),
        () {
          Navigator.pushNamed(context, '/studentNotes');
        },
      ),
    ];

    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 4,
      mainAxisSpacing: 14,
      crossAxisSpacing: 10,
      childAspectRatio: .78,
      children: tools.map(_toolItem).toList(),
    );
  }

  Widget _toolItem(_Tool tool) {
    return GestureDetector(
      onTap: tool.onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: tool.bg,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Icon(tool.icon, color: tool.color, size: 28),
          ),
          const SizedBox(height: 7),
          Text(
            tool.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: textDark,
            ),
          ),
        ],
      ),
    );
  }

  Widget _todayClasses(String uid, Map<String, dynamic> profile) {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day);
    final end = DateTime(now.year, now.month, now.day + 1);

    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: _list('classes'),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _emptyCard(
            Icons.error_outline_rounded,
            "Could not load today's classes.",
          );
        }

        if (!snapshot.hasData) return _loadingCard();

        final items = _sorted(
          snapshot.data!
              .where((item) => matchesAcademic(item, profile))
              .toList(),
          'startAt',
          from: start,
          to: end,
          limit: 50,
        );

        if (items.isEmpty) {
          return _emptyCard(
            Icons.free_breakfast_rounded,
            'No classes scheduled today.',
          );
        }

        return Column(
          children: items.map((item) {
            final subject = (item['subject'] ?? 'Class').toString();
            final teacher = (item['teacher'] ?? '').toString();
            final room = (item['room'] ?? '').toString();
            final startTime = _toDate(item['startAt']);
            final endTime = _toDate(item['endAt']);

            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: _card(),
              child: Row(
                children: [
                  Container(
                    width: 4,
                    height: 46,
                    decoration: BoxDecoration(
                      color: primary,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          subject,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          [
                            if (teacher.isNotEmpty) teacher,
                            if (room.isNotEmpty) 'Room $room',
                          ].join('  •  '),
                          style: const TextStyle(
                            color: textGrey,
                            fontSize: 11.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (startTime != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE8EFFF),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        endTime == null
                            ? TimeOfDay.fromDateTime(startTime).format(context)
                            : '${TimeOfDay.fromDateTime(startTime).format(context)}\n'
                                  '${TimeOfDay.fromDateTime(endTime).format(context)}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: primary,
                          fontSize: 10.5,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                ],
              ),
            );
          }).toList(),
        );
      },
    );
  }

  Widget _assignments(String uid, Map<String, dynamic> profile) {
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: _list('assignments'),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _emptyCard(
            Icons.error_outline_rounded,
            'Could not load assignments.',
          );
        }

        if (!snapshot.hasData) return _loadingCard();

        final items = _sorted(snapshot.data!, 'dueDate', upcomingOnly: true);

        if (items.isEmpty) {
          return _emptyCard(Icons.task_alt_rounded, 'No upcoming assignments.');
        }

        return Column(
          children: items.map((item) {
            final dueDate = _toDate(item['dueDate']);

            return _listTile(
              icon: Icons.assignment_rounded,
              color: const Color(0xFFF59E0B),
              bg: const Color(0xFFFEF3C7),
              title: (item['title'] ?? 'Assignment').toString(),
              subtitle: (item['courseName'] ?? '').toString(),
              trailing: dueDate == null
                  ? null
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        const Text(
                          'Due',
                          style: TextStyle(color: textGrey, fontSize: 10),
                        ),
                        Text(
                          _formatDate(dueDate),
                          style: const TextStyle(
                            color: Color(0xFFD97706),
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
            );
          }).toList(),
        );
      },
    );
  }

  Widget _quizzes(String uid, Map<String, dynamic> profile) {
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: _list('quizzes'),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _emptyCard(
            Icons.error_outline_rounded,
            'Could not load quizzes.',
          );
        }

        if (!snapshot.hasData) return _loadingCard();

        final items = _sorted(snapshot.data!, 'date', upcomingOnly: true);

        if (items.isEmpty) {
          return _emptyCard(
            Icons.lightbulb_outline_rounded,
            'No upcoming quizzes.',
          );
        }

        return Column(
          children: items.map((item) {
            final questionCount = item['questionCount'];
            final duration = item['durationMinutes'];

            return _listTile(
              icon: Icons.quiz_rounded,
              color: const Color(0xFF8B5CF6),
              bg: const Color(0xFFEDE9FE),
              title: (item['title'] ?? 'Quiz').toString(),
              subtitle: (item['courseName'] ?? '').toString(),
              trailing: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  if (questionCount != null)
                    Text(
                      '$questionCount Questions',
                      style: const TextStyle(color: textGrey, fontSize: 10.5),
                    ),
                  if (duration != null)
                    Text(
                      '$duration min',
                      style: const TextStyle(
                        color: Color(0xFF7C3AED),
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                ],
              ),
            );
          }).toList(),
        );
      },
    );
  }

  Widget _listTile({
    required IconData icon,
    required Color color,
    required Color bg,
    required String title,
    required String subtitle,
    Widget? trailing,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: _card(),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: color, size: 23),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13.5,
                  ),
                ),
                if (subtitle.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: textGrey, fontSize: 11.5),
                    ),
                  ),
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }

  Widget _academicChip(Map<String, dynamic> data) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFE8EFFF),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          const Icon(Icons.school_rounded, color: primary, size: 19),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              Academic.label(data),
              style: const TextStyle(
                color: primary,
                fontWeight: FontWeight.w600,
                fontSize: 12.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _academicCard(BuildContext context, String uid) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF3C7),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.info_outline_rounded,
            color: Color(0xFFD97706),
            size: 26,
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Complete your profile',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: Color(0xFF92400E),
                  ),
                ),
                SizedBox(height: 3),
                Text(
                  'Add your department, semester and section to see your classes.',
                  style: TextStyle(
                    fontSize: 12,
                    color: Color(0xFF92400E),
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          ElevatedButton(
            onPressed: () => _openAcademicSheet(context, uid),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFD97706),
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  void _openAcademicSheet(BuildContext context, String uid) {
    String? department;
    int? semester;
    String? section;
    var saving = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => StatefulBuilder(
        builder: (ctx, setSheet) => Container(
          padding: EdgeInsets.fromLTRB(
            22,
            22,
            22,
            MediaQuery.of(ctx).viewInsets.bottom + 22,
          ),
          decoration: const BoxDecoration(
            color: Color(0xFFF4F6FB),
            borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
          ),
          child: SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Your class',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Pick the department, semester and section you study in.',
                  style: TextStyle(color: textGrey, fontSize: 12.5),
                ),
                const SizedBox(height: 18),
                AcademicPicker(
                  department: department,
                  semester: semester,
                  section: section,
                  onDepartment: (value) => setSheet(() => department = value),
                  onSemester: (value) => setSheet(() => semester = value),
                  onSection: (value) => setSheet(() => section = value),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed:
                        department == null ||
                            semester == null ||
                            section == null ||
                            saving
                        ? null
                        : () async {
                            setSheet(() => saving = true);

                            try {
                              await SupabaseDatabase.instance
                                  .ref('users/$uid')
                                  .update({
                                    'department': department,
                                    'semester': semester,
                                    'section': section,
                                  });

                              if (sheetContext.mounted) {
                                Navigator.pop(sheetContext);
                              }
                            } catch (error) {
                              setSheet(() => saving = false);

                              if (ctx.mounted) {
                                ScaffoldMessenger.of(ctx).showSnackBar(
                                  SnackBar(
                                    content: Text('Could not save: $error'),
                                  ),
                                );
                              }
                            }
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: saving
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: Colors.white,
                            ),
                          )
                        : const Text(
                            'Save',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _accountCard(
    BuildContext context,
    String name,
    String email,
    String photoUrl,
  ) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: _card(),
      child: Row(
        children: [
          CircleAvatar(
            radius: 23,
            backgroundColor: const Color(0xFFE8EFFF),
            backgroundImage: photoUrl.isNotEmpty
                ? NetworkImage(photoUrl)
                : null,
            child: photoUrl.isEmpty
                ? Text(
                    _firstLetter(name),
                    style: const TextStyle(
                      color: primary,
                      fontWeight: FontWeight.bold,
                    ),
                  )
                : null,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 3),
                Text(
                  email,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: textGrey, fontSize: 12),
                ),
              ],
            ),
          ),
          Material(
            color: const Color(0xFFFEE2E2),
            borderRadius: BorderRadius.circular(12),
            child: IconButton(
              tooltip: 'Log out',
              onPressed: () async {
                await SupabaseAuthCompat.instance.signOut();

                if (!context.mounted) return;

                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (_) => LoginScreen()),
                  (route) => false,
                );
              },
              icon: const Icon(Icons.logout_rounded, color: Colors.redAccent),
            ),
          ),
        ],
      ),
    );
  }

  void _showNotifications(BuildContext context, Map<String, dynamic> profile) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => NotificationsScreen(profile: profile)),
    );
  }

  Widget _loadingCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: _card(),
      child: const Center(
        child: SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(strokeWidth: 2.5, color: primary),
        ),
      ),
    );
  }

  Widget _emptyCard(IconData icon, String text) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
      decoration: _card(),
      child: Column(
        children: [
          Icon(icon, color: const Color(0xFFB6C2DA), size: 34),
          const SizedBox(height: 8),
          Text(
            text,
            textAlign: TextAlign.center,
            style: const TextStyle(color: textGrey, fontSize: 13),
          ),
        ],
      ),
    );
  }
}

class _Tool {
  final IconData icon;
  final String title;
  final Color color;
  final Color bg;
  final VoidCallback onTap;

  const _Tool(this.icon, this.title, this.color, this.bg, this.onTap);
}
