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
@immutable
class QuizSessionState {
  const QuizSessionState({
    required this.questions,
    required this.index,
    required this.answers,
    this.selectedIndex,
    this.checked = false,
    this.loading = false,
    this.startedAt,
  });

  const QuizSessionState.loading()
      : questions = const [],
        index = 0,
        answers = const [],
        selectedIndex = null,
        checked = false,
        loading = true,
        startedAt = null;

  final List<QuizQuestion> questions;
  final int index;

  /// Answers given so far, in order.
  final List<AnsweredQuestion> answers;

  /// The option the student has tapped but not yet submitted.
  final int? selectedIndex;

  /// Whether the current answer has been submitted and feedback is showing.
  final bool checked;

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

  /// Only the wrong ones, which is what a student should review.
  List<AnsweredQuestion> get mistakes =>
      answers.where((a) => !a.isCorrect).toList();

  QuizSessionState copyWith({
    List<QuizQuestion>? questions,
    int? index,
    List<AnsweredQuestion>? answers,
    int? selectedIndex,
    bool clearSelection = false,
    bool? checked,
    bool? loading,
    DateTime? startedAt,
  }) {
    return QuizSessionState(
      questions: questions ?? this.questions,
      index: index ?? this.index,
      answers: answers ?? this.answers,
      selectedIndex:
          clearSelection ? null : (selectedIndex ?? this.selectedIndex),
      checked: checked ?? this.checked,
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

  /// Taps an option. Ignored once the answer is submitted, so a student
  /// cannot quietly change their answer after seeing the result.
  void select(int optionIndex) {
    if (state.checked) return;
    state = state.copyWith(selectedIndex: optionIndex);
  }

  /// Submits the selected option and reveals whether it was right.
  void check() {
    final question = state.current;
    final selected = state.selectedIndex;
    if (question == null || selected == null || state.checked) return;

    state = state.copyWith(
      checked: true,
      answers: [
        ...state.answers,
        AnsweredQuestion(question: question, selectedIndex: selected),
      ],
    );
  }

  /// Moves to the next question, recording the attempt if this was the last.
  Future<void> next() async {
    if (!state.checked) return;

    final nextIndex = state.index + 1;
    state = state.copyWith(
      index: nextIndex,
      checked: false,
      clearSelection: true,
    );

    if (nextIndex >= state.questions.length) {
      await _recordAttempt();
    }
  }

  Future<void> _recordAttempt() async {
    final answers = state.answers;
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
