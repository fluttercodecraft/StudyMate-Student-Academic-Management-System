import 'package:flutter/material.dart';
import 'package:study_mate/core/constants/app_constants.dart';
import 'package:study_mate/core/services/supabase_auth_compat.dart';
import 'package:study_mate/core/services/supabase_database.dart';
import 'package:study_mate/core/theme/app_colors.dart';
import 'package:study_mate/core/utils/date_formatter.dart';
import 'package:study_mate/core/widgets/custom_app_bar.dart';
import 'package:study_mate/core/widgets/custom_card.dart';
import 'package:study_mate/core/widgets/empty_state.dart';

class AttendanceScreen extends StatelessWidget {
  const AttendanceScreen({super.key});

  Color _statusColor(String status) {
    return switch (status) {
      'present' => AppColors.success,
      'late' => AppColors.warning,
      _ => AppColors.error,
    };
  }

  String _statusLabel(String status) {
    return switch (status) {
      'present' => 'Present',
      'late' => 'Late',
      _ => 'Absent',
    };
  }

  @override
  Widget build(BuildContext context) {
    final user = SupabaseAuthCompat.instance.currentUser;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          const AppGradientHeader(
            title: 'Attendance',
            icon: Icons.fact_check_rounded,
          ),
          Expanded(
            child: user == null
                ? const Center(child: Text('Please log in again.'))
                : StreamBuilder<DatabaseEvent>(
                    stream: SupabaseDatabase.instance.ref('attendance').onValue,
                    builder: (context, snap) {
                      if (snap.hasError) {
                        return EmptyState(
                          icon: Icons.error_outline_rounded,
                          title: 'Unable to load attendance',
                          message: '${snap.error}',
                        );
                      }
                      if (!snap.hasData) return const LoadingState();

                      final att = snap.data!.snapshot.value;
                      final records = <Map<String, dynamic>>[];

                      if (att is Map) {
                        att.forEach((_, sheet) {
                          if (sheet is! Map) return;
                          if (sheet['records'] is Map &&
                              (sheet['records'] as Map)[user.uid] is Map) {
                            final mine =
                                (sheet['records'] as Map)[user.uid] as Map;
                            records.add({
                              'subject':
                                  (sheet['courseName'] ?? 'Class').toString(),
                              'startAt': sheet['date'],
                              'status': mine['status']?.toString() ?? 'absent',
                            });
                          } else if ((sheet['studentId'] ?? sheet['student_id'])
                                  ?.toString() ==
                              user.uid) {
                            records.add({
                              'subject': (sheet['courseName'] ??
                                      sheet['course_name'] ??
                                      'Class')
                                  .toString(),
                              'startAt': sheet['timestamp'] ?? sheet['date'],
                              'status': (sheet['status'] ?? 'absent').toString(),
                            });
                          }
                        });
                      }

                      if (records.isEmpty) {
                        return const EmptyState(
                          icon: Icons.fact_check_rounded,
                          title: 'No attendance yet',
                          message:
                              'Your attendance will appear here once your teachers mark it.',
                        );
                      }

                      records.sort((a, b) {
                        final x = DateFormatter.parse(a['startAt']);
                        final y = DateFormatter.parse(b['startAt']);
                        if (x == null || y == null) return 0;
                        return y.compareTo(x);
                      });

                      return _content(records);
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _content(List<Map<String, dynamic>> records) {
    final total = records.length;
    final present = records.where((r) => r['status'] == 'present').length;
    final late = records.where((r) => r['status'] == 'late').length;
    final absent = total - present - late;
    final attended = present + late;
    final percent = (attended * 100 / total).round();
    final healthy = percent >= AppConstants.requiredAttendancePercent;
    final statusColor = healthy ? AppColors.success : AppColors.error;

    final byCourse = <String, List<int>>{};
    for (final r in records) {
      final list = byCourse.putIfAbsent(r['subject'] as String, () => [0, 0]);
      list[1]++;
      if (r['status'] != 'absent') list[0]++;
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 30),
      children: [
        AppCard(
          padding: const EdgeInsets.all(18),
          margin: EdgeInsets.zero,
          child: Row(
            children: [
              SizedBox(
                width: 96,
                height: 96,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: 96,
                      height: 96,
                      child: CircularProgressIndicator(
                        value: attended / total,
                        strokeWidth: 9,
                        backgroundColor: AppColors.progressTrack,
                        color: statusColor,
                        strokeCap: StrokeCap.round,
                      ),
                    ),
                    Text(
                      '$percent%',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: statusColor,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 20),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      healthy ? 'Good attendance' : 'Attendance is low',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      healthy
                          ? 'You attended $attended of $total classes.'
                          : 'Below ${AppConstants.requiredAttendancePercent}%. You attended $attended of $total classes.',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12.5,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 10,
                      runSpacing: 4,
                      children: [
                        _dot(AppColors.success, '$present Present'),
                        _dot(AppColors.warning, '$late Late'),
                        _dot(AppColors.error, '$absent Absent'),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        const SectionHeader(title: 'By course'),
        ...byCourse.entries.map((entry) {
          final pct = (entry.value[0] * 100 / entry.value[1]).round();
          final ok = pct >= AppConstants.requiredAttendancePercent;
          final barColor = ok ? AppColors.success : AppColors.error;

          return AppCard(
            padding: const EdgeInsets.all(14),
            margin: const EdgeInsets.only(bottom: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        entry.key,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13.5,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    Text(
                      '$pct%',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: barColor,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '${entry.value[0]} of ${entry.value[1]} classes',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 11.5,
                  ),
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: entry.value[0] / entry.value[1],
                    minHeight: 6,
                    backgroundColor: AppColors.progressTrack,
                    color: barColor,
                  ),
                ),
              ],
            ),
          );
        }),
        const SizedBox(height: 14),
        const SectionHeader(title: 'History'),
        ...records.map((r) {
          final date = DateFormatter.parse(r['startAt']);
          final status = r['status'] as String;
          final color = _statusColor(status);

          return AppCard(
            padding: const EdgeInsets.all(14),
            margin: const EdgeInsets.only(bottom: 10),
            child: Row(
              children: [
                Container(
                  width: 4,
                  height: 38,
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        r['subject'] as String,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13.5,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      if (date != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 3),
                          child: Text(
                            DateFormatter.dayShort(date),
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 11.5,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: .12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    _statusLabel(status),
                    style: TextStyle(
                      color: color,
                      fontSize: 11.5,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  Widget _dot(Color color, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(
          text,
          style: const TextStyle(fontSize: 10.5, color: AppColors.textSecondary),
        ),
      ],
    );
  }
}
