import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:study_mate/models/quiz.dart';

class QuizService {
  final SupabaseClient _client = Supabase.instance.client;

  QuizModel _fromRow(Map<String, dynamic> row) {
    final rawQuestions = row['questions'];
    final questions = rawQuestions is List
        ? rawQuestions.whereType<Map>().map((raw) {
            final item = Map<String, dynamic>.from(raw);
            final rawOptions = item['options'];
            return QuizQuestionModel(
              question: item['question']?.toString() ?? '',
              options: rawOptions is List
                  ? rawOptions.map((value) => value.toString()).toList()
                  : const <String>[],
              // Student RPC deliberately omits this field.
              correctIndex: item['correctIndex'] is num
                  ? (item['correctIndex'] as num).toInt()
                  : null,
            );
          }).toList()
        : <QuizQuestionModel>[];

    return QuizModel(
      id: row['id'].toString(),
      title: row['title']?.toString() ?? 'Quiz',
      courseId: (row['course_id'] ?? row['courseId'] ?? '').toString(),
      courseName: (row['course_name'] ?? row['courseName'] ?? '').toString(),
      date: DateTime.tryParse(row['date']?.toString() ?? '') ?? DateTime.now(),
      durationMinutes: ((row['duration_minutes'] ?? row['durationMinutes'] ?? 15) as num).toInt(),
      teacherId: (row['teacher_id'] ?? row['teacherId'] ?? '').toString(),
      createdAt: DateTime.tryParse(
            (row['created_at'] ?? row['createdAt'] ?? '').toString(),
          ) ??
          DateTime.now(),
      questions: questions,
    );
  }

  Future<({List<QuizModel> quizzes, Map<String, QuizResultModel> results})>
      loadStudentQuizzes() async {
    final uid = _client.auth.currentUser?.id;
    if (uid == null) throw StateError('Sign in is required.');

    final raw = await _client.rpc('get_student_quizzes');
    final quizzes = (raw as List)
        .whereType<Map>()
        .map((row) => _fromRow(Map<String, dynamic>.from(row)))
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));

    final resultRows = await _client
        .from('quiz_results')
        .select('quiz_id, score, total, submitted_at')
        .eq('student_id', uid);

    final results = <String, QuizResultModel>{};
    for (final row in resultRows) {
      final quizId = row['quiz_id']?.toString();
      if (quizId == null) continue;
      results[quizId] = QuizResultModel(
        quizId: quizId,
        studentId: uid,
        score: (row['score'] as num?)?.toInt() ?? 0,
        total: (row['total'] as num?)?.toInt() ?? 0,
        submittedAt: DateTime.tryParse(row['submitted_at']?.toString() ?? '') ??
            DateTime.now(),
      );
    }
    return (quizzes: quizzes, results: results);
  }

  Future<({int score, int total})> submitAnswers({
    required String quizId,
    required List<int?> answers,
  }) async {
    final result = await _client.rpc(
      'submit_quiz_answers',
      params: {
        'p_quiz_id': quizId,
        'p_answers': answers.map((answer) => answer ?? -1).toList(),
      },
    );
    final row = Map<String, dynamic>.from(result as Map);
    return (
      score: (row['score'] as num).toInt(),
      total: (row['total'] as num).toInt(),
    );
  }

  Future<void> createQuiz({
    required String title,
    required String courseId,
    required String courseName,
    required DateTime date,
    required int durationMinutes,
    required List<QuizQuestionModel> questions,
  }) async {
    final uid = _client.auth.currentUser?.id;
    if (uid == null) throw StateError('Sign in is required.');

    await _client.from('quizzes').insert({
      'title': title,
      'course_id': courseId,
      'course_name': courseName,
      'teacher_id': uid,
      'date': date.toIso8601String(),
      'duration_minutes': durationMinutes,
      'question_count': questions.length,
      'questions': questions
          .map((question) => {
                'question': question.question,
                'options': question.options,
                'correctIndex': question.correctIndex,
              })
          .toList(),
    });
  }

  Future<void> deleteQuiz(String quizId) async {
    await _client.from('quizzes').delete().eq('id', quizId);
  }

  Future<List<QuizModel>> loadTeacherQuizzes() async {
    final uid = _client.auth.currentUser?.id;
    if (uid == null) throw StateError('Sign in is required.');
    final rows = await _client
        .from('quizzes')
        .select()
        .eq('teacher_id', uid)
        .order('created_at', ascending: false);
    return rows
        .map((row) => _fromRow(Map<String, dynamic>.from(row)))
        .toList();
  }
}
