import '../models/quiz.dart';
import '../models/quiz_question.dart';

/// Storage-agnostic contract for quizzes, their questions and attempt history.
abstract interface class QuizRepository {
  /// Live list of a notebook's quizzes, with question counts and scores.
  Stream<List<Quiz>> watchQuizzes(String notebookId);

  /// Live view of a single quiz — its counts and best score as attempts land.
  /// Emits null if the quiz is deleted while a screen is watching it.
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

  /// The most recent completed attempts across every quiz, each joined to its
  /// quiz title, for the progress screen's per-quiz list.
  Future<List<QuizAttemptSummary>> recentAttempts({int limit = 20});

  /// Questions the student has missed, across all quizzes, weakest first — the
  /// "review your mistakes" set. A question leaves the set once answered right
  /// often enough that it is no longer missed more than it is nailed.
  Future<List<QuizQuestion>> weakQuestions({int limit = 30});

  /// Folds a weak-spot review round into each question's running tally, so a
  /// question mastered in review drops out of [weakQuestions] next time.
  Future<void> recordReview(Map<String, bool> resultsByQuestionId);
}
