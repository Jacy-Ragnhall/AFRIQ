import 'package:flutter/foundation.dart';

/// How well a student recalled a card, as reported by them after seeing the
/// answer. Maps onto the SM-2 quality scale.
enum ReviewGrade {
  /// Complete blank — the card resets to the start of the schedule.
  forgot('forgot', 0, 'Forgot'),

  /// Recalled, but only after real effort.
  hard('hard', 3, 'Hard'),

  /// Recalled correctly with normal effort.
  good('good', 4, 'Good'),

  /// Instant, effortless recall.
  easy('easy', 5, 'Easy');

  const ReviewGrade(this.wireName, this.quality, this.label);

  final String wireName;

  /// SM-2 quality value (0–5). Anything below 3 counts as a lapse.
  final int quality;

  final String label;

  /// Parses a stored/wire value back to a grade, defaulting to [good] for
  /// anything unrecognised so a stale or corrupt value never blocks a review.
  static ReviewGrade fromWire(String value) => ReviewGrade.values.firstWhere(
        (g) => g.wireName == value,
        orElse: () => ReviewGrade.good,
      );

  bool get isLapse => quality < 3;
}

/// A single question-and-answer card.
///
/// Scheduling state lives on the card rather than in a separate table: a card
/// is always reviewed as a whole, and splitting it would mean a join on every
/// study session for no benefit.
@immutable
class Flashcard {
  const Flashcard({
    required this.id,
    required this.deckId,
    required this.notebookId,
    required this.question,
    required this.answer,
    required this.createdAt,
    required this.updatedAt,
    this.hint,
    this.sourceTitle,
    this.repetitions = 0,
    this.intervalDays = 0,
    this.easeFactor = 2.5,
    this.dueAt,
    this.lastReviewedAt,
    this.lapses = 0,
    this.suspended = false,
  });

  final String id;
  final String deckId;
  final String notebookId;

  final String question;
  final String answer;

  /// Optional nudge shown before the answer is revealed.
  final String? hint;

  /// Which source this came from, so a student can tell whether a card is
  /// from their own notes or from a past paper.
  final String? sourceTitle;

  // --- SM-2 scheduling state -------------------------------------------

  /// Consecutive successful reviews. Reset to 0 on a lapse.
  final int repetitions;

  /// Days until the next review, as of the last one.
  final int intervalDays;

  /// SM-2 ease factor. Higher means the card is easier and intervals grow
  /// faster. Never allowed below 1.3.
  final double easeFactor;

  /// When this card is next due. Null means it has never been reviewed and
  /// is therefore due immediately.
  final DateTime? dueAt;

  final DateTime? lastReviewedAt;

  /// How many times this card has been forgotten after being learned.
  /// A high count is the signal for "this card is badly written".
  final int lapses;

  /// Suspended cards stay in the deck but never come up for review.
  final bool suspended;

  final DateTime createdAt;
  final DateTime updatedAt;

  bool get isNew => repetitions == 0 && lastReviewedAt == null;

  /// Whether this card should appear in a study session started at [now].
  bool isDue(DateTime now) {
    if (suspended) return false;
    final due = dueAt;
    if (due == null) return true; // never reviewed
    return !due.isAfter(now);
  }

  /// A card that keeps being forgotten is usually badly generated rather than
  /// genuinely hard — surfaced in the UI so the student can edit or delete it.
  bool get isLeech => lapses >= 4;

  /// Returns a copy with the given fields replaced.
  ///
  /// Identity and provenance — id, deck, notebook, source, createdAt — are
  /// held fixed and cannot be passed in: a review or an edit changes a card's
  /// content and schedule, never which card it is or where it came from.
  Flashcard copyWith({
    String? question,
    String? answer,
    String? hint,
    int? repetitions,
    int? intervalDays,
    double? easeFactor,
    DateTime? dueAt,
    DateTime? lastReviewedAt,
    int? lapses,
    bool? suspended,
    DateTime? updatedAt,
  }) {
    return Flashcard(
      id: id,
      deckId: deckId,
      notebookId: notebookId,
      question: question ?? this.question,
      answer: answer ?? this.answer,
      hint: hint ?? this.hint,
      sourceTitle: sourceTitle,
      repetitions: repetitions ?? this.repetitions,
      intervalDays: intervalDays ?? this.intervalDays,
      easeFactor: easeFactor ?? this.easeFactor,
      dueAt: dueAt ?? this.dueAt,
      lastReviewedAt: lastReviewedAt ?? this.lastReviewedAt,
      lapses: lapses ?? this.lapses,
      suspended: suspended ?? this.suspended,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  // Equality covers only the fields a rebuilt list cares about: content,
  // schedule position (dueAt/repetitions), and suspension. The finer SM-2
  // bookkeeping (easeFactor, lapses, timestamps) is left out on purpose so
  // lists do not churn on changes the student cannot see.
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Flashcard &&
          other.id == id &&
          other.question == question &&
          other.answer == answer &&
          other.dueAt == dueAt &&
          other.repetitions == repetitions &&
          other.suspended == suspended;

  @override
  int get hashCode =>
      Object.hash(id, question, answer, dueAt, repetitions, suspended);
}
