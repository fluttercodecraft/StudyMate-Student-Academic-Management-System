import 'package:flutter/material.dart';
import 'package:study_mate/core/services/supabase_auth_compat.dart';
import 'package:study_mate/core/services/supabase_database.dart';
import 'package:study_mate/core/theme/app_colors.dart';
import 'package:study_mate/core/utils/date_formatter.dart';
import 'package:study_mate/core/utils/ui_helper.dart';
import 'package:study_mate/core/widgets/custom_app_bar.dart';
import 'package:study_mate/core/widgets/custom_button.dart';
import 'package:study_mate/core/widgets/custom_card.dart';
import 'package:study_mate/core/widgets/empty_state.dart';
import 'package:study_mate/features/teacher/screens/add_class_screen.dart';

class TeacherClassesScreen extends StatefulWidget {
  const TeacherClassesScreen({super.key});

  @override
  State<TeacherClassesScreen> createState() => _TeacherClassesScreenState();
}

class _TeacherClassesScreenState extends State<TeacherClassesScreen> {
  bool _showPast = false;

  Future<void> _confirmDelete(
    BuildContext context,
    String id,
    String subject,
  ) async {
    final ok = await UiHelper.confirmDialog(
      context,
      title: 'Delete class?',
      message: 'This "$subject" class will be removed for students.',
      confirmLabel: 'Delete',
      isDestructive: true,
    );
    if (ok) await SupabaseDatabase.instance.ref('classes/$id').remove();
  }

  @override
  Widget build(BuildContext context) {
    final user = SupabaseAuthCompat.instance.currentUser;

    return Scaffold(
      backgroundColor: AppColors.teacherBackground,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const AddClassScreen()),
        ),
        backgroundColor: AppColors.secondary,
        foregroundColor: AppColors.surface,
        icon: const Icon(Icons.add_rounded),
        label: const Text('New', style: TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: Column(
        children: [
          const AppGradientHeader(
            title: 'My Classes',
            gradientColors: AppGradientHeader.teacherGradient,
          ),
          Expanded(
            child: user == null
                ? const Center(child: Text('Please log in again.'))
                : StreamBuilder<DatabaseEvent>(
                    stream: SupabaseDatabase.instance.ref('classes').onValue,
                    builder: (context, snap) {
                      if (snap.hasError) {
                        return EmptyState(
                          icon: Icons.error_outline_rounded,
                          title: 'Unable to load',
                          message: '${snap.error}',
                          accentColor: AppColors.secondary,
                        );
                      }
                      if (!snap.hasData) {
                        return const LoadingState(color: AppColors.secondary);
                      }

                      final raw = snap.data!.snapshot.value;
                      final all = <Map<String, dynamic>>[];

                      if (raw is Map) {
                        raw.forEach((key, value) {
                          if (value is Map) {
                            final c = Map<String, dynamic>.from(value);
                            if (c['teacherId']?.toString() == user.uid) {
                              c['classId'] = c['classId'] ?? key;
                              all.add(c);
                            }
                          }
                        });
                      }

                      final now = DateTime.now();
                      int byStart(
                        Map<String, dynamic> a,
                        Map<String, dynamic> b,
                      ) {
                        final x = DateFormatter.parse(a['startAt']);
                        final y = DateFormatter.parse(b['startAt']);
                        if (x == null || y == null) return 0;
                        return x.compareTo(y);
                      }

                      final upcoming = all.where((c) {
                        final e = DateFormatter.parse(c['endAt']);
                        return e == null || !e.isBefore(now);
                      }).toList()
                        ..sort(byStart);
                      final past = all.where((c) {
                        final e = DateFormatter.parse(c['endAt']);
                        return e != null && e.isBefore(now);
                      }).toList()
                        ..sort((a, b) => byStart(b, a));

                      final list = _showPast ? past : upcoming;

                      return Column(
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(20, 18, 20, 4),
                            child: Row(
                              children: [
                                AppFilterChip(
                                  label: 'Upcoming (${upcoming.length})',
                                  selected: !_showPast,
                                  selectedColor: AppColors.secondary,
                                  onTap: () =>
                                      setState(() => _showPast = false),
                                ),
                                const SizedBox(width: 10),
                                AppFilterChip(
                                  label: 'Past (${past.length})',
                                  selected: _showPast,
                                  selectedColor: AppColors.secondary,
                                  onTap: () => setState(() => _showPast = true),
                                ),
                              ],
                            ),
                          ),
                          Expanded(
                            child: list.isEmpty
                                ? EmptyState(
                                    icon: Icons.calendar_month_rounded,
                                    title: _showPast
                                        ? 'No past classes'
                                        : 'No classes scheduled',
                                    message: _showPast
                                        ? 'Finished classes will appear here.'
                                        : 'Tap "New" to schedule your first class.',
                                    accentColor: AppColors.secondary,
                                  )
                                : ListView.builder(
                                    padding: const EdgeInsets.fromLTRB(
                                      20,
                                      12,
                                      20,
                                      90,
                                    ),
                                    itemCount: list.length,
                                    itemBuilder: (context, i) =>
                                        _card(context, list[i]),
                                  ),
                          ),
                        ],
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _card(BuildContext context, Map<String, dynamic> c) {
    final id = c['classId'].toString();
    final subject = (c['subject'] ?? 'Class').toString();
    final room = (c['room'] ?? '').toString();
    final s = DateFormatter.parse(c['startAt']);
    final e = DateFormatter.parse(c['endAt']);

    return AppCard(
      borderRadius: 20,
      hasShadow: false,
      borderColor: AppColors.secondary.withValues(alpha: .18),
      child: Row(
        children: [
          const IconBadge(
            icon: Icons.calendar_month_rounded,
            color: AppColors.secondary,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  subject,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.teacherDark,
                  ),
                ),
                const SizedBox(height: 4),
                if (s != null)
                  Text(
                    '${DateFormatter.dayShort(s)}  •  ${TimeOfDay.fromDateTime(s).format(context)}'
                    '${e == null ? '' : ' - ${TimeOfDay.fromDateTime(e).format(context)}'}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                if (room.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Text(
                      'Room $room',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          IconButton(
            onPressed: () => _confirmDelete(context, id, subject),
            icon: const Icon(
              Icons.delete_outline_rounded,
              color: AppColors.error,
            ),
          ),
        ],
      ),
    );
  }
}
