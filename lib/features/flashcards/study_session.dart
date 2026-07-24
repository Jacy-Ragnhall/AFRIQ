import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../domain/models/flashcard.dart';
import '../../domain/services/spaced_repetition.dart';

/// State of one study run through a deck.
@immutable
class StudySessionState {
  const StudySessionState({
    required this.queue,
    required this.index,
    required this.answerRevealed,
    required this.reviewed,
    required this.correct,
    this.loading = false,
  });

  const StudySessionState.loading()
      : queue = const [],
        index = 0,
        answerRevealed = false,
        reviewed = 0,
        correct = 0,
        loading = true;

  /// Cards to review, built once at session start. Fixed for the session so
  /// the progress bar means something — recomputing from the database after
  /// each answer would make the total jump around as due dates change.
  final List<Flashcard> queue;

  final int index;
  final bool answerRevealed;

  /// How many cards have been graded this session.
  final int reviewed;

  /// How many were graded better than "forgot".
  final int correct;

  final bool loading;

  Flashcard? get current => index < queue.length ? queue[index] : null;

  bool get isFinished => !loading && index >= queue.length;

  int get total => queue.length;

  double get progress => total == 0 ? 0 : index / total;

  /// Share graded correctly, for the summary screen.
  int get accuracyPercent =>
      reviewed == 0 ? 0 : ((correct / reviewed) * 100).round();

  StudySessionState copyWith({
    List<Flashcard>? queue,
    int? index,
    bool? answerRevealed,
    int? reviewed,
    int? correct,
    bool? loading,
  }) {
    return StudySessionState(
      queue: queue ?? this.queue,
      index: index ?? this.index,
      answerRevealed: answerRevealed ?? this.answerRevealed,
      reviewed: reviewed ?? this.reviewed,
      correct: correct ?? this.correct,
      loading: loading ?? this.loading,
    );
  }
}

/// Drives a study session for one deck.
///
/// The family argument is the deck id, which Riverpod 3 passes to the
/// notifier's constructor rather than to `build`.
class StudySessionNotifier extends Notifier<StudySessionState> {
  StudySessionNotifier(this.deckId);

  final String deckId;

  @override
  StudySessionState build() {
    _load();
    return const StudySessionState.loading();
  }

  Future<void> _load() async {
    final cards = await ref.read(deckRepositoryProvider).listCards(deckId);
    final queue = SpacedRepetition.buildQueue(cards, now: DateTime.now());
    // The notifier can outlive its widget; bail if it was disposed mid-load.
    if (!ref.mounted) return;
    state = StudySessionState(
      queue: queue,
      index: 0,
      answerRevealed: false,
      reviewed: 0,
      correct: 0,
    );
  }

  void revealAnswer() {
    if (state.answerRevealed) return;
    state = state.copyWith(answerRevealed: true);
  }

  /// Grades the current card, schedules it, and advances.
  Future<void> grade(ReviewGrade grade) async {
    final card = state.current;
    if (card == null) return;

    final updated = SpacedRepetition.applyReview(
      card,
      grade,
      now: DateTime.now(),
    );
    await ref.read(deckRepositoryProvider).saveCard(updated);

    // Record the review for the progress streak. One card at a time keeps the
    // count honest even if the student quits mid-session.
    await ref
        .read(progressRepositoryProvider)
        .addCardsReviewed(ref.read(currentUserIdProvider), 1);

    if (!ref.mounted) return;
    final next = state.index + 1;
    state = state.copyWith(
      index: next,
      answerRevealed: false,
      reviewed: state.reviewed + 1,
      correct: state.correct + (grade.isLapse ? 0 : 1),
    );

    // Grading changes when cards next come up, so the reminder is rebuilt once
    // the session ends rather than after every card.
    if (next >= state.queue.length) {
      await ref.read(rescheduleRemindersProvider)();
    }
  }

  /// Starts again, picking up anything that came due during the session.
  Future<void> restart() async {
    state = const StudySessionState.loading();
    await _load();
  }
}

final studySessionProvider = NotifierProvider.family<
    StudySessionNotifier, StudySessionState, String>(
  StudySessionNotifier.new,
);
