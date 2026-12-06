import 'package:flutter/material.dart';
import 'package:study_mate/core/services/supabase_database.dart';
import 'package:study_mate/core/theme/app_colors.dart';
import 'package:study_mate/core/utils/date_formatter.dart';
import 'package:study_mate/core/widgets/academic_picker.dart';
import 'package:study_mate/core/widgets/custom_app_bar.dart';
import 'package:study_mate/core/widgets/custom_card.dart';
import 'package:study_mate/core/widgets/empty_state.dart';

class TimetableScreen extends StatelessWidget {
  final Map<String, dynamic> profile;

  const TimetableScreen({super.key, this.profile = const {}});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          const AppGradientHeader(
            title: 'Timetable',
            icon: Icons.calendar_month_rounded,
          ),
          Expanded(
            child: StreamBuilder<DatabaseEvent>(
              stream: SupabaseDatabase.instance.ref('classes').onValue,
              builder: (context, snap) {
                if (snap.hasError) {
                  return EmptyState(
                    icon: Icons.error_outline_rounded,
                    title: 'Unable to load timetable',
                    message: '${snap.error}',
                  );
                }
                if (!snap.hasData) return const LoadingState();

                final raw = snap.data!.snapshot.value;
                final now = DateTime.now();
                final startOfToday = DateTime(now.year, now.month, now.day);
                final items = <Map<String, dynamic>>[];

                if (raw is Map) {
                  raw.forEach((_, value) {
                    if (value is Map) {
                      final c = Map<String, dynamic>.from(value);
                      final s = DateFormatter.parse(c['startAt']);
                      if (s != null &&
                          !s.isBefore(startOfToday) &&
                          matchesAcademic(c, profile)) {
                        items.add(c);
                      }
                    }
                  });
                }

                items.sort((a, b) => DateFormatter.parse(a['startAt'])!
                    .compareTo(DateFormatter.parse(b['startAt'])!));

                if (items.isEmpty) {
                  return const EmptyState(
                    icon: Icons.calendar_month_rounded,
                    title: 'No upcoming classes',
                    message:
                        'Classes scheduled by your teachers will appear here.',
                  );
                }

                final groups = <String, List<Map<String, dynamic>>>{};
                for (final c in items) {
                  final label = DateFormatter.relativeDayLabel(
                    DateFormatter.parse(c['startAt'])!,
                  );
                  groups.putIfAbsent(label, () => []).add(c);
                }

                return ListView(
                  padding: const EdgeInsets.fromLTRB(18, 20, 18, 30),
                  children: [
                    for (final entry in groups.entries) ...[
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: SectionHeader(title: entry.key),
                      ),
                      ...entry.value.map((c) => _classCard(context, c)),
                      const SizedBox(height: 10),
                    ],
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _classCard(BuildContext context, Map<String, dynamic> c) {
    final subject = (c['subject'] ?? 'Class').toString();
    final teacher = (c['teacher'] ?? '').toString();
    final room = (c['room'] ?? '').toString();
    final s = DateFormatter.parse(c['startAt'])!;
    final e = DateFormatter.parse(c['endAt']);
    final now = DateTime.now();
    final live = !s.isAfter(now) && e != null && e.isAfter(now);

    return AppCard(
      padding: EdgeInsets.zero,
      margin: const EdgeInsets.only(bottom: 10),
      child: IntrinsicHeight(
        child: Row(
          children: [
            Container(
              width: 82,
              padding: const EdgeInsets.symmetric(vertical: 14),
              decoration: BoxDecoration(
                color: live ? AppColors.primary : AppColors.primaryLight,
                borderRadius: const BorderRadius.horizontal(
                  left: Radius.circular(18),
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    TimeOfDay.fromDateTime(s).format(context),
                    style: TextStyle(
                      color: live ? AppColors.surface : AppColors.primary,
                      fontWeight: FontWeight.bold,
                      fontSize: 12.5,
                    ),
                  ),
                  if (e != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      TimeOfDay.fromDateTime(e).format(context),
                      style: TextStyle(
                        color: live
                            ? Colors.white70
                            : AppColors.textSecondary,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            subject,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14.5,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        if (live)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.successLight,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Text(
                              'Live now',
                              style: TextStyle(
                                color: AppColors.successDark,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(
                      [
                        if (teacher.isNotEmpty) teacher,
                        if (room.isNotEmpty) 'Room $room',
                      ].join('  •  '),
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
