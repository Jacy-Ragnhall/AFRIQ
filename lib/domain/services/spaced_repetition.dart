import '../models/flashcard.dart';

/// SM-2 spaced repetition scheduling.
///
/// The algorithm behind Anki and SuperMemo: cards a student finds easy come
/// back exponentially less often, cards they forget reset to the start. This
/// is what makes a deck a study tool rather than a list — reviewing 40 cards
/// daily is not sustainable through a GCE year, reviewing the 8 that are
/// actually due is.
///
/// Pure functions with no clock of their own: `now` is always passed in, which
/// is what makes the behaviour testable.
abstract final class SpacedRepetition {
  /// Ease is never allowed below this. SM-2's floor — without it, a card the
  /// student keeps failing collapses to reviewing every few minutes forever.
  static const double minEaseFactor = 1.3;

  /// Intervals in days for the first two successful reviews. After that the
  /// interval is previous × ease.
  static const int firstInterval = 1;
  static const int secondInterval = 6;

  /// Applies a review outcome and returns the card with updated scheduling.
  static Flashcard applyReview(
    Flashcard card,
    ReviewGrade grade, {
    required DateTime now,
  }) {
    final quality = grade.quality;

    // SM-2 ease adjustment. Worse recall lowers ease more steeply than good
    // recall raises it, so a card that is genuinely hard converges downward.
    final rawEase = card.easeFactor +
        (0.1 - (5 - quality) * (0.08 + (5 - quality) * 0.02));
    final ease = rawEase < minEaseFactor ? minEaseFactor : rawEase;

    if (grade.isLapse) {
      // Forgotten: back to the beginning, but keep the (reduced) ease so the
      // card's difficulty history is not thrown away.
      return card.copyWith(
        repetitions: 0,
        intervalDays: firstInterval,
        easeFactor: ease,
        lapses: card.lapses + 1,
        dueAt: _addDays(now, firstInterval),
        lastReviewedAt: now,
        updatedAt: now,
      );
    }

    final repetitions = card.repetitions + 1;
    final interval = switch (repetitions) {
      1 => firstInterval,
      2 => secondInterval,
      _ => _grow(card.intervalDays, ease),
    };

    return card.copyWith(
      repetitions: repetitions,
      intervalDays: interval,
      easeFactor: ease,
      dueAt: _addDays(now, interval),
      lastReviewedAt: now,
      updatedAt: now,
    );
  }

  /// Next interval for a mature card, rounded up so it never stalls.
  static int _grow(int previousInterval, double ease) {
    final base = previousInterval <= 0 ? secondInterval : previousInterval;
    final next = (base * ease).ceil();
    // A very long interval is useless for an exam candidate with a date in
    // mind; two years is well past any exam cycle.
    return next.clamp(1, 730);
  }

  /// Adds whole days, normalised to the start of that day.
  ///
  /// Due dates are day-granular on purpose: a student who reviews at 6am
  /// should still get the card the next morning, not 24 hours later to the
  /// minute.
  static DateTime _addDays(DateTime now, int days) {
    final date = DateTime(now.year, now.month, now.day).add(
      Duration(days: days),
    );
    return date;
  }

  /// Builds a study queue from a deck's cards.
  ///
  /// Due cards come first, oldest due date first, so the most overdue material
  /// is seen while attention is freshest. New cards follow, capped so a freshly
  /// generated 60-card deck does not present all 60 at once.
  static List<Flashcard> buildQueue(
    List<Flashcard> cards, {
    required DateTime now,
    int newCardLimit = 20,
    int totalLimit = 60,
  }) {
    final due = <Flashcard>[];
    final fresh = <Flashcard>[];

    for (final card in cards) {
      if (card.suspended) continue;
      if (card.isNew) {
        fresh.add(card);
      } else if (card.isDue(now)) {
        due.add(card);
      }
    }

    due.sort((a, b) {
      final aDue = a.dueAt;
      final bDue = b.dueAt;
      if (aDue == null || bDue == null) return 0;
      return aDue.compareTo(bDue);
    });

    final queue = <Flashcard>[
      ...due,
      ...fresh.take(newCardLimit),
    ];

    return queue.length <= totalLimit
        ? queue
        : queue.sublist(0, totalLimit);
  }

  /// How many cards are waiting right now, for the deck list badge.
  static int dueCount(List<Flashcard> cards, {required DateTime now}) {
    return cards.where((c) => !c.suspended && c.isDue(now)).length;
  }
}
