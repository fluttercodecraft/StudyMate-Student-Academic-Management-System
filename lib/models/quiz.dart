/// Represents a single multiple-choice question in a [QuizModel].
class QuizQuestionModel {
  final String question;
  final List<String> options;
  final int correctIndex;

  const QuizQuestionModel({
    required this.question,
    required this.options,
    required this.correctIndex,
  });
}

/// Represents a quiz scheduled by a teacher.
class QuizModel {
  final String id;
  final String title;
  final String courseId;
  final String courseName;
  final DateTime date;
  final int durationMinutes;
  final String teacherId;
  final DateTime createdAt;
  final List<QuizQuestionModel> questions;

  const QuizModel({
    required this.id,
    required this.title,
    required this.courseId,
    required this.courseName,
    required this.date,
    required this.durationMinutes,
    required this.teacherId,
    required this.createdAt,
    required this.questions,
  });

  int get questionCount => questions.length;
}

/// Represents a student's completed quiz result.
class QuizResultModel {
  final String quizId;
  final String studentId;
  final int score;
  final int total;
  final DateTime submittedAt;

  const QuizResultModel({
    required this.quizId,
    required this.studentId,
    required this.score,
    required this.total,
    required this.submittedAt,
  });
}

