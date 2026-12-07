import 'package:flutter/material.dart';
import 'package:study_mate/core/theme/app_colors.dart';
import 'package:study_mate/core/utils/date_formatter.dart';
import 'package:study_mate/core/utils/ui_helper.dart';
import 'package:study_mate/core/widgets/academic_picker.dart';
import 'package:study_mate/core/widgets/custom_app_bar.dart';
import 'package:study_mate/core/widgets/custom_card.dart';
import 'package:study_mate/core/widgets/empty_state.dart';
import 'package:study_mate/data/dummy_data.dart';
import 'package:study_mate/features/teacher/screens/add_note_screen.dart';
import 'package:study_mate/models/note_item.dart';

class TeacherNotesScreen extends StatelessWidget {
  const TeacherNotesScreen({super.key});

  Future<void> _delete(BuildContext context, NoteItemModel n) async {
    final ok = await UiHelper.confirmDialog(
      context,
      title: 'Delete notes?',
      message:
          '"${n.title.isEmpty ? 'Untitled' : n.title}" will be removed for all students.',
      confirmLabel: 'Delete',
      isDestructive: true,
    );
    if (!ok) return;
    AppDataStore.instance.deleteNote(n.id);
  }

  @override
  Widget build(BuildContext context) {
    final store = AppDataStore.instance;

    return Scaffold(
      backgroundColor: AppColors.teacherBackground,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const AddNoteScreen()),
        ),
        backgroundColor: AppColors.secondary,
        foregroundColor: AppColors.surface,
        icon: const Icon(Icons.add_rounded),
        label: const Text('New Notes'),
      ),
      body: Column(
        children: [
          const AppGradientHeader(
            title: 'Notes',
            gradientColors: AppGradientHeader.teacherGradient,
          ),
          Expanded(
            child: AnimatedBuilder(
              animation: store,
              builder: (context, _) {
                final uid = store.currentUser?.id;
                if (uid == null) {
                  return const Center(child: Text('Please log in again.'));
                }

                final notes = store.notes
                    .where((n) => n.teacherId == uid)
                    .toList()
                  ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

                if (notes.isEmpty) {
                  return const EmptyState(
                    icon: Icons.sticky_note_2_rounded,
                    title: 'No notes posted yet',
                    message:
                        'Tap "New Notes" to share learning material with a section.',
                    accentColor: AppColors.secondary,
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(18, 18, 18, 90),
                  itemCount: notes.length,
                  itemBuilder: (_, i) => _card(context, notes[i]),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _card(BuildContext context, NoteItemModel n) {
    final hasFile = n.hasFile;
    final content = n.content;

    return AppCard(
      padding: const EdgeInsets.all(15),
      hasShadow: false,
      borderColor: AppColors.secondary.withValues(alpha: .15),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconBadge(
            icon: hasFile
                ? Icons.picture_as_pdf_rounded
                : Icons.sticky_note_2_rounded,
            color: AppColors.secondary,
            size: 46,
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  n.title.isEmpty ? 'Untitled' : n.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14.5,
                    color: AppColors.teacherDark,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  n.courseName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.secondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (content.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 5),
                    child: Text(
                      content,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                        height: 1.4,
                      ),
                    ),
                  ),
                const SizedBox(height: 8),
                Text(
                  [
                    Academic.labelFromValues(
                      department: n.department,
                      semester: n.semester,
                      section: n.section,
                    ),
                    DateFormatter.fullDate(n.createdAt),
                    if (hasFile) 'PDF',
                  ].where((e) => e.isNotEmpty).join('  •  '),
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 11.5,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: () => _delete(context, n),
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
