import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:study_mate/core/services/supabase_service.dart';
import 'package:study_mate/core/theme/app_colors.dart';
import 'package:study_mate/core/utils/date_formatter.dart';
import 'package:study_mate/core/utils/ui_helper.dart';
import 'package:study_mate/core/widgets/custom_app_bar.dart';
import 'package:study_mate/core/widgets/empty_state.dart';
import 'package:study_mate/core/widgets/quiz_card.dart';
import 'package:study_mate/features/student/screens/quiz_play_screen.dart';
import 'package:study_mate/models/quiz.dart';

class _QuizPageData {
  final List<QuizModel> quizzes;
  final Map<String, QuizResultModel> results;

  const _QuizPageData(this.quizzes, this.results);
}

class QuizzesScreen extends StatefulWidget {
  const QuizzesScreen({super.key});

  @override
  State<QuizzesScreen> createState() => _QuizzesScreenState();
}

class _QuizzesScreenState extends State<QuizzesScreen> {
  late Future<_QuizPageData> _future;

  @override
  void initState() {
    super.initState();
    _future = _loadData();
  }

  Future<_QuizPageData> _loadData() async {
    final user = SupabaseService.client.auth.currentUser;
    if (user == null) throw const AuthException('Please log in again.');

    // The RPC deliberately removes correctIndex from every question.
    final rawQuizzes = await SupabaseService.client.rpc('get_student_quizzes');
    final quizzes = (rawQuizzes as List<dynamic>).map((raw) {
      final row = Map<String, dynamic>.from(raw as Map);
      final rawQuestions = (row['questions'] as List<dynamic>? ?? const []);
      final questions = rawQuestions.map((rawQuestion) {
        final q = Map<String, dynamic>.from(rawQuestion as Map);
        return QuizQuestionModel(
          question: (q['question'] ?? '').toString(),
          options: (q['options'] as List<dynamic>? ?? const [])
              .map((option) => option.toString())
              .toList(),
          correctIndex: -1,
        );
      }).toList();

      final dateValue = row['quiz_date']?.toString() ?? '';
      final parsedDate = DateTime.tryParse(dateValue) ??
          DateTime.fromMillisecondsSinceEpoch(
            int.tryParse(dateValue) ?? 0,
          );

      return QuizModel(
        id: (row['id'] ?? row['quiz_id']).toString(),
        title: (row['title'] ?? 'Quiz').toString(),
        courseId: (row['course_id'] ?? '').toString(),
        courseName: (row['course_name'] ?? 'Course').toString(),
        date: parsedDate,
        durationMinutes: int.tryParse(
              row['duration_minutes']?.toString() ?? '',
            ) ??
            10,
        teacherId: (row['teacher_id'] ?? '').toString(),
        createdAt: DateTime.tryParse(
              row['created_at']?.toString() ?? '',
            ) ??
            DateTime.now(),
        questions: questions,
      );
    }).toList()
      ..sort((a, b) => b.date.compareTo(a.date));

    final rawResults = await SupabaseService.client
        .from('quiz_results')
        .select()
        .or('student_id.eq.${user.id},studentId.eq.${user.id}');
    final results = <String, QuizResultModel>{};
    for (final raw in rawResults) {
      final row = Map<String, dynamic>.from(raw);
      final quizId = (row['quiz_id'] ?? row['quizId'] ?? '').toString();
      if (quizId.isEmpty) continue;
      results[quizId] = QuizResultModel(
        quizId: quizId,
        studentId: user.id,
        score: int.tryParse(row['score']?.toString() ?? '') ?? 0,
        total: int.tryParse(row['total']?.toString() ?? '') ?? 0,
        submittedAt: DateTime.tryParse(
              (row['submitted_at'] ?? row['submittedAt'])?.toString() ?? '',
            ) ??
            DateTime.now(),
      );
    }

    return _QuizPageData(quizzes, results);
  }

  Future<void> _refresh() async {
    setState(() => _future = _loadData());
    await _future;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          const AppGradientHeader(title: 'Quizzes'),
          Expanded(
            child: FutureBuilder<_QuizPageData>(
              future: _future,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return EmptyState(
                    icon: Icons.cloud_off_rounded,
                    title: 'Could not load quizzes',
                    message: snapshot.error.toString(),
                    actionLabel: 'Retry',
                    onAction: _refresh,
                  );
                }

                final data = snapshot.data!;
                if (data.quizzes.isEmpty) {
                  return const EmptyState(
                    icon: Icons.quiz_rounded,
                    title: 'No quizzes yet',
                    message: 'Quizzes from your teachers will appear here.',
                  );
                }

                return RefreshIndicator(
                  onRefresh: _refresh,
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(18, 20, 18, 30),
                    itemCount: data.quizzes.length,
                    itemBuilder: (context, index) {
                      final quiz = data.quizzes[index];
                      final result = data.results[quiz.id];
                      return _buildQuizItem(context, quiz, result);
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
    QuizModel quiz,
    QuizResultModel? mine,
  ) {
    final title = quiz.title.isEmpty ? 'Quiz' : quiz.title;
    final now = DateTime.now();

    late String badge;
    late Color badgeColor;
    late Color badgeBg;

    if (mine != null) {
      badge = 'Score ${mine.score}/${mine.total}';
      badgeColor = AppColors.successDark;
      badgeBg = AppColors.successLight;
    } else if (quiz.date.isAfter(now)) {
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
      courseName: quiz.courseName,
      metaText: [
        DateFormatter.shortDateWithTime(context, quiz.date),
        '${quiz.questionCount} questions',
        '${quiz.durationMinutes} min',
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
        } else if (quiz.date.isAfter(now)) {
          UiHelper.showSnackBar(
            context,
            'This quiz opens on ${DateFormatter.shortDateWithTime(context, quiz.date)}.',
          );
        } else {
          final submitted = await Navigator.push<bool>(
            context,
            MaterialPageRoute(builder: (_) => QuizPlayScreen(quiz: quiz)),
          );
          if (submitted == true && mounted) {
            await _refresh();
          }
        }
      },
    );
  }
}
