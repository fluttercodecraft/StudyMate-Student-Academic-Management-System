import 'package:flutter/material.dart';
import 'package:study_mate/Services/quiz_service.dart';
import 'package:study_mate/core/theme/app_colors.dart';
import 'package:study_mate/core/utils/date_formatter.dart';
import 'package:study_mate/core/utils/ui_helper.dart';
import 'package:study_mate/core/widgets/custom_app_bar.dart';
import 'package:study_mate/core/widgets/empty_state.dart';
import 'package:study_mate/core/widgets/quiz_card.dart';
import 'package:study_mate/features/teacher/screens/add_quiz_screen.dart';
import 'package:study_mate/models/quiz.dart';

class TeacherQuizzesScreen extends StatefulWidget {
  const TeacherQuizzesScreen({super.key});

  @override
  State<TeacherQuizzesScreen> createState() => _TeacherQuizzesScreenState();
}

class _TeacherQuizzesScreenState extends State<TeacherQuizzesScreen> {
  final QuizService _quizService = QuizService();
  late Future<List<QuizModel>> _quizzesFuture;

  @override
  void initState() {
    super.initState();
    _quizzesFuture = _quizService.loadTeacherQuizzes();
  }

  Future<void> _refresh() async {
    final next = _quizService.loadTeacherQuizzes();
    setState(() => _quizzesFuture = next);
    await next;
  }

  Future<void> _confirmDelete(String id, String title) async {
    final ok = await UiHelper.confirmDialog(
      context,
      title: 'Delete quiz?',
      message: '"$title" and its student results will be removed.',
      confirmLabel: 'Delete',
      isDestructive: true,
    );
    if (!ok) return;
    try {
      await _quizService.deleteQuiz(id);
      if (!mounted) return;
      UiHelper.showSnackBar(context, 'Quiz deleted.', isSuccess: true);
      await _refresh();
    } catch (_) {
      if (mounted) {
        UiHelper.showSnackBar(
          context,
          'Could not delete quiz. Check your course permissions.',
          isSuccess: false,
        );
      }
    }
  }

  Future<void> _openCreate() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AddQuizScreen()),
    );
    if (mounted) await _refresh();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.teacherBackground,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openCreate,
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
            child: FutureBuilder<List<QuizModel>>(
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
                        'Sign in with an approved teacher account and check course ownership.',
                    accentColor: AppColors.secondary,
                  );
                }
                final items = snapshot.data ?? const <QuizModel>[];
                if (items.isEmpty) {
                  return const EmptyState(
                    icon: Icons.quiz_rounded,
                    title: 'No quizzes yet',
                    message: 'Tap "New" to create your first quiz.',
                    accentColor: AppColors.secondary,
                  );
                }
                return RefreshIndicator(
                  onRefresh: _refresh,
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 90),
                    itemCount: items.length,
                    itemBuilder: (context, i) {
                      final q = items[i];
                      final title = q.title.isEmpty ? 'Quiz' : q.title;
                      return QuizCard(
                        title: title,
                        courseName: q.courseName,
                        metaText: [
                          DateFormatter.dateWithTime(context, q.date),
                          '${q.questionCount} questions',
                          '${q.durationMinutes} min',
                        ].join('  •  '),
                        footerText: 'Results are protected by course permissions',
                        iconColor: AppColors.warning,
                        iconBgColor: AppColors.warning.withValues(alpha: .12),
                        borderColor: AppColors.warning.withValues(alpha: .25),
                        trailing: IconButton(
                          onPressed: () => _confirmDelete(q.id, title),
                          icon: const Icon(
                            Icons.delete_outline_rounded,
                            color: AppColors.error,
                          ),
                        ),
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
}
