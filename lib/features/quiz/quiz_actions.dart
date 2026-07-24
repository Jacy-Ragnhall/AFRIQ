import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../domain/models/notebook.dart';
import '../../domain/models/quiz.dart';
import '../../domain/models/quiz_difficulty.dart';

/// Write-side operations for quizzes.
class QuizActions {
  const QuizActions(this._ref);

  final Ref _ref;

  /// Generates a quiz. Throws [AiException] with a student-readable message
  /// on failure.
  Future<Quiz> generate(
    Notebook notebook, {
    int count = 10,
    QuizDifficulty difficulty = QuizDifficulty.medium,
  }) {
    return _ref.read(quizGenerationServiceProvider).generate(
          notebook: notebook,
          count: count,
          difficulty: difficulty,
        );
  }

  Future<void> delete(String quizId) =>
      _ref.read(quizRepositoryProvider).deleteQuiz(quizId);
}

final quizActionsProvider = Provider<QuizActions>((ref) => QuizActions(ref));
