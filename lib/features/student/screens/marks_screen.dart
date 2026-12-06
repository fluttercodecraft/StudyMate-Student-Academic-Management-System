import 'package:flutter/material.dart';
import 'package:study_mate/core/services/supabase_auth_compat.dart';
import 'package:study_mate/core/services/supabase_database.dart';
import 'package:study_mate/core/theme/app_colors.dart';
import 'package:study_mate/core/utils/date_formatter.dart';
import 'package:study_mate/core/widgets/custom_app_bar.dart';
import 'package:study_mate/core/widgets/custom_card.dart';
import 'package:study_mate/core/widgets/empty_state.dart';

class MarksScreen extends StatelessWidget {
  const MarksScreen({super.key});

  String _grade(double p) {
    if (p >= 80) return 'A';
    if (p >= 70) return 'B';
    if (p >= 60) return 'C';
    if (p >= 50) return 'D';
    return 'F';
  }

  Color _gradeColor(double p) {
    if (p >= 80) return AppColors.success;
    if (p >= 70) return AppColors.primary;
    if (p >= 60) return AppColors.warning;
    if (p >= 50) return AppColors.orange;
    return AppColors.error;
  }

  @override
  Widget build(BuildContext context) {
    final user = SupabaseAuthCompat.instance.currentUser;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          const AppGradientHeader(
            title: 'Marks',
            icon: Icons.bar_chart_rounded,
          ),
          Expanded(
            child: user == null
                ? const Center(child: Text('Please log in again.'))
                : StreamBuilder<DatabaseEvent>(
                    stream: SupabaseDatabase.instance.ref('marks').onValue,
                    builder: (context, snap) {
                      if (snap.hasError) {
                        return EmptyState(
                          icon: Icons.error_outline_rounded,
                          title: 'Unable to load marks',
                          message: '${snap.error}',
                        );
                      }
                      if (!snap.hasData) return const LoadingState();

                      final raw = snap.data!.snapshot.value;
                      final results = <Map<String, dynamic>>[];

                      if (raw is Map) {
                        raw.forEach((_, sheet) {
                          if (sheet is Map &&
                              sheet['records'] is Map &&
                              (sheet['records'] as Map)[user.uid] is Map) {
                            final mine =
                                (sheet['records'] as Map)[user.uid] as Map;
                            final obtained = mine['obtained'];
                            final total =
                                sheet['totalMarks'] ?? sheet['total_marks'];
                            final oNum = obtained is num
                                ? obtained
                                : num.tryParse(obtained.toString());
                            final tNum = total is num
                                ? total
                                : num.tryParse(total.toString());

                            if (oNum != null && tNum != null && tNum > 0) {
                              results.add({
                                'course': (sheet['courseName'] ??
                                        sheet['course_name'] ??
                                        'Course')
                                    .toString(),
                                'type':
                                    (sheet['type'] ?? 'Assessment').toString(),
                                'title': (sheet['title'] ?? '').toString(),
                                'obtained': oNum,
                                'total': tNum,
                                'updatedAt':
                                    sheet['updatedAt'] ?? sheet['updated_at'],
                              });
                            }
                          }
                        });
                      }

                      if (results.isEmpty) {
                        return const EmptyState(
                          icon: Icons.bar_chart_rounded,
                          title: 'No marks yet',
                          message:
                              'Your results will appear here once your teachers enter them.',
                        );
                      }

                      results.sort((a, b) {
                        final x = DateFormatter.parse(a['updatedAt']);
                        final y = DateFormatter.parse(b['updatedAt']);
                        if (x == null || y == null) return 0;
                        return y.compareTo(x);
                      });

                      return _content(results);
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _content(List<Map<String, dynamic>> results) {
    num sumObtained = 0;
    num sumTotal = 0;
    for (final r in results) {
      sumObtained += r['obtained'] as num;
      sumTotal += r['total'] as num;
    }
    final overall = sumObtained * 100 / sumTotal;
    final overallColor = _gradeColor(overall);

    final byCourse = <String, List<Map<String, dynamic>>>{};
    for (final r in results) {
      byCourse.putIfAbsent(r['course'] as String, () => []).add(r);
    }

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 20, 18, 30),
          children: [
            AppCard(
              padding: const EdgeInsets.all(18),
              margin: const EdgeInsets.only(bottom: 24),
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
                            value: (overall / 100).clamp(0.0, 1.0),
                            strokeWidth: 9,
                            backgroundColor: AppColors.progressTrack,
                            color: overallColor,
                            strokeCap: StrokeCap.round,
                          ),
                        ),
                        Text(
                          '${overall.round()}%',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: overallColor,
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
                        Row(
                          children: [
                            const Text(
                              'Overall',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: overallColor.withValues(alpha: .12),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                'Grade ${_grade(overall)}',
                                style: TextStyle(
                                  color: overallColor,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${DateFormatter.formatNumber(sumObtained)} of ${DateFormatter.formatNumber(sumTotal)} marks '
                          'across ${results.length} assessment${results.length == 1 ? '' : 's'} '
                          'in ${byCourse.length} course${byCourse.length == 1 ? '' : 's'}.',
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 12.5,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            ...byCourse.entries.map((entry) {
              num o = 0;
              num t = 0;
              for (final r in entry.value) {
                o += r['obtained'] as num;
                t += r['total'] as num;
              }
              final pct = o * 100 / t;
              final color = _gradeColor(pct);

              return AppCard(
                margin: const EdgeInsets.only(bottom: 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const IconBadge(
                          icon: Icons.menu_book_rounded,
                          color: AppColors.primary,
                          backgroundColor: AppColors.primaryLight,
                          size: 42,
                          iconSize: 22,
                          radius: 12,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                entry.key,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              Text(
                                '${DateFormatter.formatNumber(o)} / ${DateFormatter.formatNumber(t)} marks',
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 12,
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
                            '${pct.round()}%  ${_grade(pct)}',
                            style: TextStyle(
                              color: color,
                              fontWeight: FontWeight.bold,
                              fontSize: 12.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    const Divider(height: 1, color: AppColors.divider),
                    const SizedBox(height: 12),
                    ...entry.value.map((r) {
                      final ob = r['obtained'] as num;
                      final to = r['total'] as num;
                      final p = ob * 100 / to;
                      final c = _gradeColor(p);
                      final title = (r['title'] as String).isEmpty
                          ? r['type'] as String
                          : '${r['type']} • ${r['title']}';

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 13,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                ),
                                Text(
                                  '${DateFormatter.formatNumber(ob)} / ${DateFormatter.formatNumber(to)}',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                    color: c,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: LinearProgressIndicator(
                                value: (p / 100).clamp(0.0, 1.0),
                                minHeight: 6,
                                backgroundColor: AppColors.progressTrack,
                                color: c,
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}
