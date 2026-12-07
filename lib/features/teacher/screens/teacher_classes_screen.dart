import 'package:flutter/material.dart';
import 'package:study_mate/core/theme/app_colors.dart';
import 'package:study_mate/core/utils/date_formatter.dart';
import 'package:study_mate/core/utils/ui_helper.dart';
import 'package:study_mate/core/widgets/custom_app_bar.dart';
import 'package:study_mate/core/widgets/custom_button.dart';
import 'package:study_mate/core/widgets/custom_card.dart';
import 'package:study_mate/core/widgets/empty_state.dart';
import 'package:study_mate/data/dummy_data.dart';
import 'package:study_mate/features/teacher/screens/add_class_screen.dart';
import 'package:study_mate/models/class_session.dart';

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
    if (ok) AppDataStore.instance.deleteClassSession(id);
  }

  @override
  Widget build(BuildContext context) {
    final store = AppDataStore.instance;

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
            child: AnimatedBuilder(
              animation: store,
              builder: (context, _) {
                final user = store.currentUser;
                if (user == null) {
                  return const Center(child: Text('Please log in again.'));
                }

                final all = store.classes
                    .where((c) => c.teacherId == user.id)
                    .toList();
                final now = DateTime.now();

                final upcoming = all
                    .where((c) => !c.endAt.isBefore(now))
                    .toList()
                  ..sort((a, b) => a.startAt.compareTo(b.startAt));

                final past = all
                    .where((c) => c.endAt.isBefore(now))
                    .toList()
                  ..sort((a, b) => b.startAt.compareTo(a.startAt));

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
                            onTap: () => setState(() => _showPast = false),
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

  Widget _card(BuildContext context, ClassSessionModel c) {
    final subject = c.subject.isEmpty ? 'Class' : c.subject;
    final room = c.room;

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
                Text(
                  '${DateFormatter.dayShort(c.startAt)}  •  '
                  '${TimeOfDay.fromDateTime(c.startAt).format(context)} - '
                  '${TimeOfDay.fromDateTime(c.endAt).format(context)}',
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
            onPressed: () => _confirmDelete(context, c.id, subject),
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
