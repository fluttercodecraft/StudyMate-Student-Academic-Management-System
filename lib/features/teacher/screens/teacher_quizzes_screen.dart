import 'package:flutter/material.dart';
import 'package:study_mate/core/theme/app_colors.dart';
import 'package:study_mate/core/utils/date_formatter.dart';
import 'package:study_mate/core/utils/ui_helper.dart';
import 'package:study_mate/core/widgets/custom_app_bar.dart';
import 'package:study_mate/core/widgets/empty_state.dart';
import 'package:study_mate/core/widgets/quiz_card.dart';
import 'package:study_mate/data/dummy_data.dart';
import 'package:study_mate/features/teacher/screens/add_quiz_screen.dart';
import 'package:study_mate/models/quiz.dart';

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
      AppDataStore.instance.deleteQuiz(id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = AppDataStore.instance;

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
            child: AnimatedBuilder(
              animation: store,
              builder: (context, _) {
                final user = store.currentUser;
                if (user == null) {
                  return const Center(child: Text('Please log in again.'));
                }

                final items = store.quizzes
                    .where((q) => q.teacherId == user.id)
                    .toList()
                  ..sort((a, b) => b.date.compareTo(a.date));

                if (items.isEmpty) {
                  return const EmptyState(
                    icon: Icons.quiz_rounded,
                    title: 'No quizzes yet',
                    message: 'Tap "New" to create your first quiz.',
                    accentColor: AppColors.secondary,
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 90),
                  itemCount: items.length,
                  itemBuilder: (context, i) {
                    final QuizModel q = items[i];
                    final submitted = store.submissionCountForQuiz(q.id);
                    final title = q.title.isEmpty ? 'Quiz' : q.title;

                    return QuizCard(
                      title: title,
                      courseName: q.courseName,
                      metaText: [
                        DateFormatter.dateWithTime(context, q.date),
                        '${q.questionCount} questions',
                        '${q.durationMinutes} min',
                      ].join('  •  '),
                      footerText: '$submitted submitted',
                      iconColor: AppColors.warning,
                      iconBgColor: AppColors.warning.withValues(alpha: .12),
                      borderColor: AppColors.warning.withValues(alpha: .25),
                      trailing: IconButton(
                        onPressed: () => _confirmDelete(context, q.id, title),
                        icon: const Icon(
                          Icons.delete_outline_rounded,
                          color: AppColors.error,
                        ),
                      ),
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
