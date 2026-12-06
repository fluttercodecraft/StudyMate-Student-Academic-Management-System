import 'package:flutter/material.dart';
import 'package:study_mate/core/services/supabase_auth_compat.dart';
import 'package:study_mate/core/services/supabase_database.dart';
import 'package:study_mate/core/theme/app_colors.dart';
import 'package:study_mate/core/utils/date_formatter.dart';
import 'package:study_mate/core/utils/ui_helper.dart';
import 'package:study_mate/core/widgets/academic_picker.dart';
import 'package:study_mate/core/widgets/custom_app_bar.dart';
import 'package:study_mate/core/widgets/custom_card.dart';
import 'package:study_mate/core/widgets/empty_state.dart';
import 'package:study_mate/features/teacher/screens/add_note_screen.dart';

class TeacherNotesScreen extends StatelessWidget {
  const TeacherNotesScreen({super.key});

  Future<void> _delete(BuildContext context, Map<String, dynamic> n) async {
    final ok = await UiHelper.confirmDialog(
      context,
      title: 'Delete notes?',
      message:
          '"${n['title'] ?? 'Untitled'}" will be removed for all students.',
      confirmLabel: 'Delete',
      isDestructive: true,
    );
    if (!ok) return;

    final id = n['noteId'].toString();
    try {
      await SupabaseDatabase.instance.ref().update({
        'notes/$id': null,
        'noteFiles/$id': null,
      });
    } catch (e) {
      if (context.mounted) UiHelper.showSnackBar(context, 'Could not delete: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final uid = SupabaseAuthCompat.instance.currentUser?.uid;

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
            child: uid == null
                ? const Center(child: Text('Please log in again.'))
                : StreamBuilder<DatabaseEvent>(
                    stream: SupabaseDatabase.instance.ref('notes').onValue,
                    builder: (context, snap) {
                      if (snap.hasError) {
                        return EmptyState(
                          icon: Icons.error_outline_rounded,
                          title: 'Unable to load notes',
                          message: '${snap.error}',
                          accentColor: AppColors.secondary,
                        );
                      }
                      if (!snap.hasData) {
                        return const LoadingState(color: AppColors.secondary);
                      }

                      final raw = snap.data!.snapshot.value;
                      final notes = <Map<String, dynamic>>[];
                      if (raw is Map) {
                        raw.forEach((key, value) {
                          if (value is Map &&
                              value['teacherId']?.toString() == uid) {
                            final n = Map<String, dynamic>.from(value);
                            n['noteId'] = n['noteId'] ?? key;
                            notes.add(n);
                          }
                        });
                      }
                      notes.sort((a, b) {
                        final x = DateFormatter.parse(a['createdAt']);
                        final y = DateFormatter.parse(b['createdAt']);
                        if (x == null || y == null) return 0;
                        return y.compareTo(x);
                      });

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

  Widget _card(BuildContext context, Map<String, dynamic> n) {
    final hasFile = n['hasFile'] == true;
    final content = (n['content'] ?? '').toString();
    final createdAt = DateFormatter.parse(n['createdAt']);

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
                  (n['title'] ?? 'Untitled').toString(),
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
                  (n['courseName'] ?? '').toString(),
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
                    Academic.label(n),
                    if (createdAt != null) DateFormatter.fullDate(createdAt),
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
