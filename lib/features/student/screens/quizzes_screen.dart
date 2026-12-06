import 'package:flutter/material.dart';
import 'package:study_mate/core/services/supabase_auth_compat.dart';
import 'package:study_mate/core/services/supabase_database.dart';
import 'package:study_mate/core/theme/app_colors.dart';
import 'package:study_mate/core/utils/date_formatter.dart';
import 'package:study_mate/core/utils/ui_helper.dart';
import 'package:study_mate/core/widgets/custom_app_bar.dart';
import 'package:study_mate/core/widgets/empty_state.dart';
import 'package:study_mate/core/widgets/quiz_card.dart';
import 'package:study_mate/features/student/screens/quiz_play_screen.dart';

class QuizzesScreen extends StatelessWidget {
  const QuizzesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = SupabaseAuthCompat.instance.currentUser;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          const AppGradientHeader(title: 'Quizzes'),
          Expanded(
            child: user == null
                ? const Center(child: Text('Please log in again.'))
                : StreamBuilder<DatabaseEvent>(
                    stream: SupabaseDatabase.instance.ref('quizzes').onValue,
                    builder: (context, snap) {
                      if (snap.hasError) {
                        return EmptyState(
                          icon: Icons.error_outline_rounded,
                          title: 'Unable to load quizzes',
                          message: '${snap.error}',
                        );
                      }
                      if (!snap.hasData) return const LoadingState();

                      final raw = snap.data!.snapshot.value;
                      final quizzes = <Map<String, dynamic>>[];

                      if (raw is Map) {
                        raw.forEach((key, value) {
                          if (value is Map) {
                            final q = Map<String, dynamic>.from(value);
                            q['quizId'] = q['quizId'] ?? key;
                            quizzes.add(q);
                          }
                        });
                      }

                      quizzes.sort((a, b) {
                        final x = DateFormatter.parse(a['date']);
                        final y = DateFormatter.parse(b['date']);
                        if (x == null || y == null) return 0;
                        return y.compareTo(x);
                      });

                      if (quizzes.isEmpty) {
                        return const EmptyState(
                          icon: Icons.quiz_rounded,
                          title: 'No quizzes yet',
                          message: 'Quizzes from your teachers will appear here.',
                        );
                      }

                      return StreamBuilder<DatabaseEvent>(
                        stream: SupabaseDatabase.instance
                            .ref('quizResults')
                            .onValue,
                        builder: (context, resSnap) {
                          final results = resSnap.data?.snapshot.value;

                          return ListView.builder(
                            padding:
                                const EdgeInsets.fromLTRB(18, 20, 18, 30),
                            itemCount: quizzes.length,
                            itemBuilder: (context, index) {
                              final q = quizzes[index];
                              Map<String, dynamic>? mine;
                              if (results is Map) {
                                final r = results[q['quizId']];
                                if (r is Map && r[user.uid] is Map) {
                                  mine = Map<String, dynamic>.from(
                                    r[user.uid] as Map,
                                  );
                                }
                              }
                              return _buildQuizItem(context, q, mine);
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

  Widget _buildQuizItem(
    BuildContext context,
    Map<String, dynamic> q,
    Map<String, dynamic>? mine,
  ) {
    final title = (q['title'] ?? 'Quiz').toString();
    final course = (q['courseName'] ?? '').toString();
    final date = DateFormatter.parse(q['date']);
    final count = q['questionCount'] ?? 0;
    final minutes = q['durationMinutes'] ?? 0;
    final now = DateTime.now();

    late String badge;
    late Color badgeColor;
    late Color badgeBg;

    if (mine != null) {
      badge = 'Score ${mine['score']}/${mine['total']}';
      badgeColor = AppColors.successDark;
      badgeBg = AppColors.successLight;
    } else if (date != null && date.isAfter(now)) {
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
        if (date != null) DateFormatter.shortDateWithTime(context, date),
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
            'You already completed this quiz: ${mine['score']}/${mine['total']}.',
          );
        } else if (date != null && date.isAfter(now)) {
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
