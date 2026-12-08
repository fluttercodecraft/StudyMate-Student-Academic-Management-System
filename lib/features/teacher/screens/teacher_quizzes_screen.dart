import 'package:flutter/material.dart';
import 'package:study_mate/core/services/supabase_service.dart';
import 'package:study_mate/core/theme/app_colors.dart';
import 'package:study_mate/core/utils/date_formatter.dart';
import 'package:study_mate/core/utils/ui_helper.dart';
import 'package:study_mate/core/widgets/custom_app_bar.dart';
import 'package:study_mate/core/widgets/empty_state.dart';
import 'package:study_mate/core/widgets/quiz_card.dart';
import 'package:study_mate/features/teacher/screens/add_quiz_screen.dart';

class TeacherQuizzesScreen extends StatefulWidget {
  const TeacherQuizzesScreen({super.key});

  @override
  State<TeacherQuizzesScreen> createState() => _TeacherQuizzesScreenState();
}

class _TeacherQuizzesScreenState extends State<TeacherQuizzesScreen> {
  late Future<List<Map<String, dynamic>>> _future;

  @override
  void initState() {
    super.initState();
    _future = _loadQuizzes();
  }

  Future<List<Map<String, dynamic>>> _loadQuizzes() async {
    final teacherId = SupabaseService.currentUserId;
    if (teacherId == null) return [];

    final rows = await SupabaseService.client
        .from('quizzes')
        .select()
        .or('teacher_id.eq.$teacherId,teacherId.eq.$teacherId')
        .order('date', ascending: false);

    return rows.map((row) => Map<String, dynamic>.from(row)).toList();
  }

  Future<void> _reload() async {
    setState(() => _future = _loadQuizzes());
    await _future;
  }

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
    if (!ok || !mounted) return;

    try {
      await SupabaseService.client.from('quizzes').delete().eq('id', id);
      if (!mounted) return;
      UiHelper.showSnackBar(
        context,
        'Quiz deleted successfully.',
        isSuccess: true,
      );
      await _reload();
    } catch (error) {
      if (mounted) {
        UiHelper.showSnackBar(
          context,
          'Could not delete quiz: $error',
          isSuccess: false,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.teacherBackground,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final created = await Navigator.push<bool>(
            context,
            MaterialPageRoute(builder: (_) => const AddQuizScreen()),
          );
          if (created == true && mounted) await _reload();
        },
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
            child: FutureBuilder<List<Map<String, dynamic>>>(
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
                    onAction: _reload,
                    accentColor: AppColors.secondary,
                  );
                }

                final items = snapshot.data ?? const [];
                if (items.isEmpty) {
                  return const EmptyState(
                    icon: Icons.quiz_rounded,
                    title: 'No quizzes yet',
                    message: 'Tap "New" to create your first quiz.',
                    accentColor: AppColors.secondary,
                  );
                }

                return RefreshIndicator(
                  onRefresh: _reload,
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 90),
                    itemCount: items.length,
                    itemBuilder: (context, index) {
                      final row = items[index];
                      final id = (row['id'] ?? row['quizId'] ?? '').toString();
                      final title = (row['title'] ?? 'Quiz').toString();
                      final dateText = (row['date'] ?? '').toString();
                      final date = DateTime.tryParse(dateText) ?? DateTime.now();
                      final count = int.tryParse(
                            (row['question_count'] ?? row['questionCount'] ?? 0)
                                .toString(),
                          ) ??
                          ((row['questions'] as List<dynamic>?)?.length ?? 0);
                      final minutes = int.tryParse(
                            (row['duration_minutes'] ??
                                    row['durationMinutes'] ??
                                    10)
                                .toString(),
                          ) ??
                          10;

                      return QuizCard(
                        title: title,
                        courseName: (row['course_name'] ??
                                row['courseName'] ??
                                'Course')
                            .toString(),
                        metaText: [
                          DateFormatter.dateWithTime(context, date),
                          '$count questions',
                          '$minutes min',
                        ].join('  •  '),
                        footerText: 'Created',
                        iconColor: AppColors.warning,
                        iconBgColor: AppColors.warning.withValues(alpha: .12),
                        borderColor: AppColors.warning.withValues(alpha: .25),
                        trailing: IconButton(
                          onPressed: () => _confirmDelete(context, id, title),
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
