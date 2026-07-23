import '../models/quiz.dart';
import '../models/quiz_question.dart';

/// Storage-agnostic contract for quizzes, their questions and attempt history.
abstract interface class QuizRepository {
  /// Live list of a notebook's quizzes, with question counts and scores.
  Stream<List<Quiz>> watchQuizzes(String notebookId);

  Stream<Quiz?> watchQuiz(String quizId);

  /// Inserts a quiz and its questions in one transaction.
  Future<void> createWithQuestions(Quiz quiz, List<QuizQuestion> questions);

  Future<void> deleteQuiz(String quizId);

  Future<List<QuizQuestion>> listQuestions(String quizId);

  /// Records a finished attempt and folds the per-question results into each
  /// question's running tally, so weak spots emerge over time.
  Future<void> recordAttempt(
    QuizAttempt attempt, {
    required Map<String, bool> resultsByQuestionId,
  });

  /// Attempt history for one quiz, most recent first.
  Future<List<QuizAttempt>> listAttempts(String quizId);
}
