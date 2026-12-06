import 'package:flutter/material.dart';
import 'package:study_mate/core/services/supabase_auth_compat.dart';
import 'package:study_mate/core/services/supabase_database.dart';
import 'package:study_mate/core/theme/app_colors.dart';
import 'package:study_mate/core/utils/date_formatter.dart';
import 'package:study_mate/core/utils/ui_helper.dart';
import 'package:study_mate/core/widgets/custom_app_bar.dart';
import 'package:study_mate/core/widgets/empty_state.dart';
import 'package:study_mate/core/widgets/quiz_card.dart';
import 'package:study_mate/features/teacher/screens/add_quiz_screen.dart';

class TeacherQuizzesScreen extends StatelessWidget {
  const TeacherQuizzesScreen({super.key});

  Future<void> _confirmDelete(
    BuildContext context,
    String id,
    String title,
  ) async {
    final ok = await UiHelper.confirmDialog(
      context,
      title: 'Delete quiz?',
      message: '"$title" and all student results will be removed.',
      confirmLabel: 'Delete',
      isDestructive: true,
    );
    if (ok) {
      await SupabaseDatabase.instance.ref('quizzes/$id').remove();
      await SupabaseDatabase.instance.ref('quizResults/$id').remove();
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = SupabaseAuthCompat.instance.currentUser;

    return Scaffold(
      backgroundColor: AppColors.teacherBackground,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const AddQuizScreen()),
        ),
        backgroundColor: AppColors.warning,
        foregroundColor: AppColors.surface,
        icon: const Icon(Icons.add_rounded),
        label: const Text('New', style: TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: Column(
        children: [
          const AppGradientHeader(
            title: 'My Quizzes',
            gradientColors: AppGradientHeader.teacherGradient,
          ),
          Expanded(
            child: user == null
                ? const Center(child: Text('Please log in again.'))
                : StreamBuilder<DatabaseEvent>(
                    stream: SupabaseDatabase.instance.ref('quizzes').onValue,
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
                      final items = <Map<String, dynamic>>[];

                      if (raw is Map) {
                        raw.forEach((key, value) {
                          if (value is Map) {
                            final q = Map<String, dynamic>.from(value);
                            if (q['teacherId']?.toString() == user.uid) {
                              q['quizId'] = q['quizId'] ?? key;
                              items.add(q);
                            }
                          }
                        });
                      }

                      items.sort((a, b) {
                        final x = DateFormatter.parse(a['date']);
                        final y = DateFormatter.parse(b['date']);
                        if (x == null || y == null) return 0;
                        return y.compareTo(x);
                      });

                      if (items.isEmpty) {
                        return const EmptyState(
                          icon: Icons.quiz_rounded,
                          title: 'No quizzes yet',
                          message: 'Tap "New" to create your first quiz.',
                          accentColor: AppColors.secondary,
                        );
                      }

                      return StreamBuilder<DatabaseEvent>(
                        stream: SupabaseDatabase.instance
                            .ref('quizResults')
                            .onValue,
                        builder: (context, resSnap) {
                          final results = resSnap.data?.snapshot.value;

                          return ListView.builder(
                            padding: const EdgeInsets.fromLTRB(20, 20, 20, 90),
                            itemCount: items.length,
                            itemBuilder: (context, i) {
                              final q = items[i];
                              final id = q['quizId'].toString();
                              final title = (q['title'] ?? 'Quiz').toString();
                              final course = (q['courseName'] ?? '').toString();
                              final date = DateFormatter.parse(q['date']);
                              final count = q['questionCount'] ?? 0;
                              final minutes = q['durationMinutes'] ?? 0;

                              var submitted = 0;
                              if (results is Map) {
                                final r = results[id];
                                if (r is Map) submitted = r.length;
                              }

                              return QuizCard(
                                title: title,
                                courseName: course,
                                metaText: [
                                  if (date != null)
                                    DateFormatter.dateWithTime(context, date),
                                  '$count questions',
                                  '$minutes min',
                                ].join('  •  '),
                                footerText: '$submitted submitted',
                                iconColor: AppColors.warning,
                                iconBgColor:
                                    AppColors.warning.withValues(alpha: .12),
                                borderColor:
                                    AppColors.warning.withValues(alpha: .25),
                                trailing: IconButton(
                                  onPressed: () =>
                                      _confirmDelete(context, id, title),
                                  icon: const Icon(
                                    Icons.delete_outline_rounded,
                                    color: AppColors.error,
                                  ),
                                ),
                              );
                            },
                          );
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
