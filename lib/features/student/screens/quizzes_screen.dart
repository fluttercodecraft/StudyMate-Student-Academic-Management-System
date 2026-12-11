import 'package:flutter/material.dart';
import 'package:study_mate/Services/quiz_service.dart';
import 'package:study_mate/core/theme/app_colors.dart';
import 'package:study_mate/core/utils/date_formatter.dart';
import 'package:study_mate/core/utils/ui_helper.dart';
import 'package:study_mate/core/widgets/custom_app_bar.dart';
import 'package:study_mate/core/widgets/empty_state.dart';
import 'package:study_mate/core/widgets/quiz_card.dart';
import 'package:study_mate/features/student/screens/quiz_play_screen.dart';
import 'package:study_mate/models/quiz.dart';

class QuizzesScreen extends StatefulWidget {
  const QuizzesScreen({super.key});

  @override
  State<QuizzesScreen> createState() => _QuizzesScreenState();
}

class _QuizzesScreenState extends State<QuizzesScreen> {
  final QuizService _quizService = QuizService();
  late Future<({List<QuizModel> quizzes, Map<String, QuizResultModel> results})>
      _quizzesFuture;

  @override
  void initState() {
    super.initState();
    _quizzesFuture = _quizService.loadStudentQuizzes();
  }

  Future<void> _refresh() async {
    final next = _quizService.loadStudentQuizzes();
    setState(() => _quizzesFuture = next);
    await next;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          const AppGradientHeader(title: 'Quizzes'),
          Expanded(
            child: FutureBuilder<
                ({List<QuizModel> quizzes, Map<String, QuizResultModel> results})>(
              future: _quizzesFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return const EmptyState(
                    icon: Icons.lock_outline_rounded,
                    title: 'Quizzes unavailable',
                    message:
                        'Sign in with an approved account and check your course enrollment.',
                  );
                }
                final data = snapshot.data;
                final quizzes = data?.quizzes ?? const <QuizModel>[];
                final results =
                    data?.results ?? const <String, QuizResultModel>{};
                if (quizzes.isEmpty) {
                  return const EmptyState(
                    icon: Icons.quiz_rounded,
                    title: 'No quizzes yet',
                    message:
                        'Quizzes for courses you are enrolled in will appear here.',
                  );
                }
                return RefreshIndicator(
                  onRefresh: _refresh,
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(18, 20, 18, 30),
                    itemCount: quizzes.length,
                    itemBuilder: (context, index) {
                      final quiz = quizzes[index];
                      return _buildQuizItem(
                        context,
                        quiz,
                        results[quiz.id],
                      );
                    },
                  ),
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
      onTap: () async {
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
          await Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => QuizPlayScreen(quiz: q)),
          );
          if (mounted) await _refresh();
        }
      },
    );
  }
}
