import 'package:afriq/domain/models/study_progress.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime(2026, 7, 24, 15, 30);
  DateTime daysAgo(int n) => DateTime(2026, 7, 24).subtract(Duration(days: n));

  StudyDay day(int ago, {int cards = 0, int quizzes = 0, int? best}) =>
      StudyDay(
        day: daysAgo(ago),
        cardsReviewed: cards,
        quizzesCompleted: quizzes,
        quizBestPercent: best,
      );

  group('streak', () {
    test('is zero with no activity', () {
      final p = StudyProgress.fromDays(const [], now: now);
      expect(p.currentStreak, 0);
      expect(p.longestStreak, 0);
      expect(p.hasActivity, isFalse);
    });

    test('counts consecutive days up to today', () {
      final p = StudyProgress.fromDays([
        day(0, cards: 5),
        day(1, cards: 3),
        day(2, cards: 8),
      ], now: now);
      expect(p.currentStreak, 3);
    });

    // Not having studied *yet* today should not read as a broken streak —
    // yesterday's streak is still alive until the day ends.
    test('a streak ending yesterday still counts when today is empty', () {
      final p = StudyProgress.fromDays([
        day(1, cards: 4),
        day(2, cards: 4),
      ], now: now);
      expect(p.currentStreak, 2);
    });

    test('a gap breaks the current streak', () {
      final p = StudyProgress.fromDays([
        day(0, cards: 4),
        // day 1 missing
        day(2, cards: 4),
        day(3, cards: 4),
      ], now: now);
      expect(p.currentStreak, 1);
    });

    test('longest streak is found even when not current', () {
      final p = StudyProgress.fromDays([
        day(0, cards: 1),
        // gap
        day(3, cards: 1),
        day(4, cards: 1),
        day(5, cards: 1),
        day(6, cards: 1),
      ], now: now);
      expect(p.currentStreak, 1);
      expect(p.longestStreak, 4);
    });

    test('a quiz-only day still counts toward the streak', () {
      final p = StudyProgress.fromDays([
        day(0, quizzes: 1),
        day(1, cards: 2),
      ], now: now);
      expect(p.currentStreak, 2);
    });
  });

  group('totals', () {
    test('sums cards and quizzes across days', () {
      final p = StudyProgress.fromDays([
        day(0, cards: 5, quizzes: 1, best: 60),
        day(1, cards: 3, quizzes: 2, best: 90),
        day(2, cards: 2, best: 40),
      ], now: now);
      expect(p.totalCards, 10);
      expect(p.totalQuizzes, 3);
      expect(p.bestQuizPercent, 90);
    });

    test('best quiz score is null until a quiz is taken', () {
      final p = StudyProgress.fromDays([day(0, cards: 5)], now: now);
      expect(p.bestQuizPercent, isNull);
    });
  });

  group('today', () {
    test('reflects today when present', () {
      final p = StudyProgress.fromDays([day(0, cards: 7)], now: now);
      expect(p.today.studied, isTrue);
      expect(p.today.cardsReviewed, 7);
    });

    test('is an empty day when nothing studied today', () {
      final p = StudyProgress.fromDays([day(3, cards: 7)], now: now);
      expect(p.today.studied, isFalse);
    });
  });
}
