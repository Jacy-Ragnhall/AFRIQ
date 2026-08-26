import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../app/providers.dart';
import '../../domain/models/quiz.dart';
import '../../domain/models/quiz_question.dart';

/// One answered question, kept for the review screen.
@immutable
class AnsweredQuestion {
  const AnsweredQuestion({
    required this.question,
    required this.selectedIndex,
  });

  final QuizQuestion question;
  final int selectedIndex;

  bool get isCorrect => question.isCorrectChoice(selectedIndex);

  String get selectedAnswer =>
      selectedIndex >= 0 && selectedIndex < question.options.length
          ? question.options[selectedIndex]
          : '';
}

/// State of one run through a quiz.
///
/// Answers are never revealed mid-quiz: the student picks an option and moves
/// on with no hint of right or wrong, and every question is only marked and
/// explained on the results screen once the whole quiz is done. That mirrors a
/// real exam, where you do not learn each answer as you go.
@immutable
class QuizSessionState {
  const QuizSessionState({
    required this.questions,
    required this.index,
    required this.answers,
    this.selectedIndex,
    this.loading = false,
    this.startedAt,
  });

  const QuizSessionState.loading()
      : questions = const [],
        index = 0,
        answers = const [],
        selectedIndex = null,
        loading = true,
        startedAt = null;

  final List<QuizQuestion> questions;
  final int index;

  /// Answers given so far, in order. Populated as the student advances, but
  /// not shown until the quiz ends.
  final List<AnsweredQuestion> answers;

  /// The option currently tapped for this question, if any.
  final int? selectedIndex;

  final bool loading;
  final DateTime? startedAt;

  QuizQuestion? get current =>
      index < questions.length ? questions[index] : null;

  bool get isFinished => !loading && index >= questions.length;

  int get total => questions.length;

  double get progress => total == 0 ? 0 : index / total;

  int get correctCount => answers.where((a) => a.isCorrect).length;

  int get scorePercent =>
      answers.isEmpty ? 0 : ((correctCount / answers.length) * 100).round();

  /// Only the wrong ones, for a shorter "focus on these" list.
  List<AnsweredQuestion> get mistakes =>
      answers.where((a) => !a.isCorrect).toList();

  QuizSessionState copyWith({
    List<QuizQuestion>? questions,
    int? index,
    List<AnsweredQuestion>? answers,
    int? selectedIndex,
    bool clearSelection = false,
    bool? loading,
    DateTime? startedAt,
  }) {
    return QuizSessionState(
      questions: questions ?? this.questions,
      index: index ?? this.index,
      answers: answers ?? this.answers,
      selectedIndex:
          clearSelection ? null : (selectedIndex ?? this.selectedIndex),
      loading: loading ?? this.loading,
      startedAt: startedAt ?? this.startedAt,
    );
  }
}

/// Drives one attempt at a quiz.
class QuizSessionNotifier extends Notifier<QuizSessionState> {
  QuizSessionNotifier(this.quizId);

  final String quizId;

  static const _uuid = Uuid();

  @override
  QuizSessionState build() {
    _load();
    return const QuizSessionState.loading();
  }

  Future<void> _load() async {
    final questions =
        await ref.read(quizRepositoryProvider).listQuestions(quizId);
    if (!ref.mounted) return;
    state = QuizSessionState(
      questions: questions,
      index: 0,
      answers: const [],
      startedAt: DateTime.now(),
    );
  }

  /// Taps an option for the current question. Freely changeable until the
  /// student advances — there is no reveal to lock it against.
  void select(int optionIndex) {
    state = state.copyWith(selectedIndex: optionIndex);
  }

  /// Records the current answer and moves on. Marking and explanations are
  /// deferred to the results screen, so nothing is revealed here.
  Future<void> next() async {
    final question = state.current;
    final selected = state.selectedIndex;
    if (question == null || selected == null) return;

    final answers = [
      ...state.answers,
      AnsweredQuestion(question: question, selectedIndex: selected),
    ];
    final nextIndex = state.index + 1;

    state = state.copyWith(
      index: nextIndex,
      answers: answers,
      clearSelection: true,
    );

    if (nextIndex >= state.questions.length) {
      await _recordAttempt(answers);
    }
  }

  Future<void> _recordAttempt(List<AnsweredQuestion> answers) async {
    if (answers.isEmpty) return;

    final now = DateTime.now();
    final attempt = QuizAttempt(
      id: _uuid.v4(),
      quizId: quizId,
      correctCount: answers.where((a) => a.isCorrect).length,
      totalCount: answers.length,
      startedAt: state.startedAt ?? now,
      completedAt: now,
    );

    await ref.read(quizRepositoryProvider).recordAttempt(
          attempt,
          resultsByQuestionId: {
            for (final a in answers) a.question.id: a.isCorrect,
          },
        );

    // Feed the completed quiz into the progress streak, keeping the best
    // score of the day.
    await ref.read(progressRepositoryProvider).addQuizCompleted(
          ref.read(currentUserIdProvider),
          attempt.scorePercent,
        );

    // Refresh the per-quiz list on the progress screen so this attempt shows.
    if (ref.mounted) ref.invalidate(recentQuizAttemptsProvider);
  }

  /// Starts the quiz over from the first question.
  Future<void> restart() async {
    state = const QuizSessionState.loading();
    await _load();
  }
}

final quizSessionProvider =
    NotifierProvider.family<QuizSessionNotifier, QuizSessionState, String>(
  QuizSessionNotifier.new,
);
