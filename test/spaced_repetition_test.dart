import 'package:afriq/domain/models/flashcard.dart';
import 'package:afriq/domain/services/spaced_repetition.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime(2026, 7, 23, 9);

  Flashcard card({
    int repetitions = 0,
    int intervalDays = 0,
    double easeFactor = 2.5,
    int lapses = 0,
    DateTime? dueAt,
    DateTime? lastReviewedAt,
    bool suspended = false,
  }) {
    return Flashcard(
      id: 'c1',
      deckId: 'd1',
      notebookId: 'n1',
      question: 'What is the capital of Cameroon?',
      answer: 'YaoundÃ©',
      repetitions: repetitions,
      intervalDays: intervalDays,
      easeFactor: easeFactor,
      lapses: lapses,
      dueAt: dueAt,
      lastReviewedAt: lastReviewedAt,
      suspended: suspended,
      createdAt: now,
      updatedAt: now,
    );
  }

  /// Whole days between the review moment and the new due date.
  int daysUntilDue(Flashcard reviewed) {
    final due = reviewed.dueAt!;
    final today = DateTime(now.year, now.month, now.day);
    return due.difference(today).inDays;
  }

  group('SM-2 intervals', () {
    test('first success schedules one day out', () {
      final r = SpacedRepetition.applyReview(card(), ReviewGrade.good, now: now);
      expect(r.repetitions, 1);
      expect(r.intervalDays, 1);
      expect(daysUntilDue(r), 1);
    });

    test('second success schedules six days out', () {
      final r = SpacedRepetition.applyReview(
        card(repetitions: 1, intervalDays: 1),
        ReviewGrade.good,
        now: now,
      );
      expect(r.repetitions, 2);
      expect(r.intervalDays, 6);
      expect(daysUntilDue(r), 6);
    });

    test('third and later successes multiply by the ease factor', () {
      final r = SpacedRepetition.applyReview(
        card(repetitions: 2, intervalDays: 6, easeFactor: 2.5),
        ReviewGrade.good,
        now: now,
      );
      expect(r.repetitions, 3);
      // 6 * ease, where ease is unchanged at 2.5 for a "good" grade.
      expect(r.intervalDays, 15);
    });

    test('intervals grow, so a well-known card is seen less often', () {
      var c = card();
      final intervals = <int>[];
      for (var i = 0; i < 5; i++) {
        c = SpacedRepetition.applyReview(c, ReviewGrade.good, now: now);
        intervals.add(c.intervalDays);
      }
      // 1, 6, then previous x 2.5 rounded up: 15, 37.5->38, 95.
      expect(intervals, [1, 6, 15, 38, 95]);
      // The whole point of spaced repetition: strictly increasing.
      for (var i = 1; i < intervals.length; i++) {
        expect(intervals[i], greaterThan(intervals[i - 1]));
      }
    });

    test('interval is capped so it never exceeds two years', () {
      final r = SpacedRepetition.applyReview(
        card(repetitions: 9, intervalDays: 5000, easeFactor: 2.5),
        ReviewGrade.easy,
        now: now,
      );
      expect(r.intervalDays, 730);
    });
  });

  group('lapses', () {
    test('forgetting resets repetitions and counts a lapse', () {
      final r = SpacedRepetition.applyReview(
        card(repetitions: 5, intervalDays: 90, lapses: 1),
        ReviewGrade.forgot,
        now: now,
      );
      expect(r.repetitions, 0);
      expect(r.intervalDays, 1);
      expect(r.lapses, 2);
      expect(daysUntilDue(r), 1);
    });

    test('forgetting lowers ease but never below the floor', () {
      var c = card(easeFactor: 1.4);
      for (var i = 0; i < 5; i++) {
        c = SpacedRepetition.applyReview(c, ReviewGrade.forgot, now: now);
      }
      expect(c.easeFactor, SpacedRepetition.minEaseFactor);
    });

    test('a repeatedly forgotten card is flagged as a leech', () {
      var c = card();
      expect(c.isLeech, isFalse);
      for (var i = 0; i < 4; i++) {
        c = SpacedRepetition.applyReview(c, ReviewGrade.forgot, now: now);
      }
      expect(c.isLeech, isTrue);
    });
  });

  group('ease factor', () {
    test('easy raises ease, hard lowers it, good leaves it alone', () {
      expect(
        SpacedRepetition.applyReview(card(), ReviewGrade.easy, now: now)
            .easeFactor,
        greaterThan(2.5),
      );
      expect(
        SpacedRepetition.applyReview(card(), ReviewGrade.hard, now: now)
            .easeFactor,
        lessThan(2.5),
      );
      expect(
        SpacedRepetition.applyReview(card(), ReviewGrade.good, now: now)
            .easeFactor,
        closeTo(2.5, 0.0001),
      );
    });

    test('a harder card ends up with shorter intervals than an easier one',
        () {
      var hard = card();
      var easy = card();
      for (var i = 0; i < 4; i++) {
        hard = SpacedRepetition.applyReview(hard, ReviewGrade.hard, now: now);
        easy = SpacedRepetition.applyReview(easy, ReviewGrade.easy, now: now);
      }
      expect(hard.intervalDays, lessThan(easy.intervalDays));
    });
  });

  group('due logic', () {
    test('a never-reviewed card is due immediately', () {
      expect(card().isNew, isTrue);
      expect(card().isDue(now), isTrue);
    });

    test('a card due tomorrow is not due today', () {
      final c = card(
        repetitions: 1,
        dueAt: DateTime(2026, 7, 24),
        lastReviewedAt: now,
      );
      expect(c.isDue(now), isFalse);
      expect(c.isDue(DateTime(2026, 7, 24, 8)), isTrue);
    });

    test('an overdue card is still due', () {
      final c = card(
        repetitions: 1,
        dueAt: DateTime(2026, 7, 1),
        lastReviewedAt: DateTime(2026, 6, 30),
      );
      expect(c.isDue(now), isTrue);
    });

    test('a suspended card is never due', () {
      final c = card(suspended: true);
      expect(c.isDue(now), isFalse);
    });
  });

  group('study queue', () {
    test('due cards come before new ones, most overdue first', () {
      final cards = [
        card().copyWith(question: 'new'),
        card(
          repetitions: 1,
          dueAt: DateTime(2026, 7, 20),
          lastReviewedAt: DateTime(2026, 7, 19),
        ).copyWith(question: 'due recently'),
        card(
          repetitions: 1,
          dueAt: DateTime(2026, 7, 1),
          lastReviewedAt: DateTime(2026, 6, 30),
        ).copyWith(question: 'very overdue'),
      ];

      final queue = SpacedRepetition.buildQueue(cards, now: now);
      expect(queue.map((c) => c.question).toList(), [
        'very overdue',
        'due recently',
        'new',
      ]);
    });

    test('new cards are capped so a fresh deck is not overwhelming', () {
      final cards = List.generate(100, (i) => card());
      final queue = SpacedRepetition.buildQueue(
        cards,
        now: now,
        newCardLimit: 20,
      );
      expect(queue, hasLength(20));
    });

    test('the queue is capped overall', () {
      final cards = List.generate(
        200,
        (i) => card(
          repetitions: 1,
          dueAt: DateTime(2026, 7, 1),
          lastReviewedAt: DateTime(2026, 6, 30),
        ),
      );
      final queue = SpacedRepetition.buildQueue(
        cards,
        now: now,
        totalLimit: 60,
      );
      expect(queue, hasLength(60));
    });

    test('suspended cards never enter the queue', () {
      final cards = [card(suspended: true), card(suspended: true)];
      expect(SpacedRepetition.buildQueue(cards, now: now), isEmpty);
    });

    test('a card reviewed today drops out of today\'s queue', () {
      final reviewed = SpacedRepetition.applyReview(
        card(),
        ReviewGrade.good,
        now: now,
      );
      expect(SpacedRepetition.buildQueue([reviewed], now: now), isEmpty);
    });
  });
}
