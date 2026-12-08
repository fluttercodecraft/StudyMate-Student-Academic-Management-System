import 'package:flutter/material.dart';
import 'package:study_mate/core/theme/app_colors.dart';
import 'package:study_mate/core/utils/date_formatter.dart';
import 'package:study_mate/core/utils/ui_helper.dart';
import 'package:study_mate/core/widgets/custom_app_bar.dart';
import 'package:study_mate/core/widgets/empty_state.dart';
import 'package:study_mate/core/widgets/quiz_card.dart';
import 'package:study_mate/data/dummy_data.dart';
import 'package:study_mate/features/student/screens/quiz_play_screen.dart';
import 'package:study_mate/models/quiz.dart';

class QuizzesScreen extends StatelessWidget {
  const QuizzesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = AppDataStore.instance;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          const AppGradientHeader(title: 'Quizzes'),
          Expanded(
            child: AnimatedBuilder(
              animation: store,
              builder: (context, _) {
                final user = store.currentUser;
                if (user == null) {
                  return const Center(child: Text('Please log in again.'));
                }

                final quizzes = List<QuizModel>.from(store.quizzes)
                  ..sort((a, b) => b.date.compareTo(a.date));

                if (quizzes.isEmpty) {
                  return const EmptyState(
                    icon: Icons.quiz_rounded,
                    title: 'No quizzes yet',
                    message: 'Quizzes from your teachers will appear here.',
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(18, 20, 18, 30),
                  itemCount: quizzes.length,
                  itemBuilder: (context, index) {
                    final q = quizzes[index];
                    final mine = store.getQuizResult(q.id, user.id);
                    return _buildQuizItem(context, q, mine);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuizItem(
    BuildContext context,
    QuizModel q,
    QuizResultModel? mine,
  ) {
    final title = q.title.isEmpty ? 'Quiz' : q.title;
    final course = q.courseName;
    final date = q.date;
    final count = q.questionCount;
    final minutes = q.durationMinutes;
    final now = DateTime.now();

    late String badge;
    late Color badgeColor;
    late Color badgeBg;

    if (mine != null) {
      badge = 'Score ${mine.score}/${mine.total}';
      badgeColor = AppColors.successDark;
      badgeBg = AppColors.successLight;
    } else if (date.isAfter(now)) {
      badge = 'Upcoming';
      badgeColor = AppColors.warningDark;
      badgeBg = AppColors.warningLight;
    } else {
      badge = 'Start';
      badgeColor = AppColors.surface;
      badgeBg = AppColors.primary;
    }

    return QuizCard(
      title: title,
      courseName: course,
      metaText: [
        DateFormatter.shortDateWithTime(context, date),
        '$count questions',
        '$minutes min',
      ].join('  •  '),
      trailing: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: badgeBg,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          badge,
          style: TextStyle(
            color: badgeColor,
            fontSize: 11,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      onTap: () {
        if (mine != null) {
          UiHelper.showSnackBar(
            context,
            'You already completed this quiz: ${mine.score}/${mine.total}.',
          );
        } else if (date.isAfter(now)) {
          UiHelper.showSnackBar(
            context,
            'This quiz opens on ${DateFormatter.shortDateWithTime(context, date)}.',
          );
        } else {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => QuizPlayScreen(quiz: q)),
          );
        }
      },
    );
  }
}
