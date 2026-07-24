import 'package:flutter/foundation.dart';

/// One day's study activity.
@immutable
class StudyDay {
  const StudyDay({
    required this.day,
    this.cardsReviewed = 0,
    this.quizzesCompleted = 0,
    this.quizBestPercent,
  });

  final DateTime day;
  final int cardsReviewed;
  final int quizzesCompleted;
  final int? quizBestPercent;

  bool get studied => cardsReviewed > 0 || quizzesCompleted > 0;

  StudyDay copyWith({
    int? cardsReviewed,
    int? quizzesCompleted,
    int? quizBestPercent,
  }) {
    return StudyDay(
      day: day,
      cardsReviewed: cardsReviewed ?? this.cardsReviewed,
      quizzesCompleted: quizzesCompleted ?? this.quizzesCompleted,
      quizBestPercent: quizBestPercent ?? this.quizBestPercent,
    );
  }
}

/// A student's study progress, rolled up from their daily activity.
///
/// Computed on device from the local record, so the progress screen always
/// works offline. A summary of the same numbers syncs to the server so it
/// survives a reinstall and a linked parent can see it.
@immutable
class StudyProgress {
  const StudyProgress({
    required this.days,
    required this.currentStreak,
    required this.longestStreak,
    required this.totalCards,
    required this.totalQuizzes,
    required this.bestQuizPercent,
    required this.today,
  });

  /// Recent days, most recent last, for the activity chart.
  final List<StudyDay> days;

  /// Consecutive days studied up to today (or yesterday, if not yet today).
  final int currentStreak;
  final int longestStreak;

  final int totalCards;
  final int totalQuizzes;
  final int? bestQuizPercent;

  /// Today's row, or an empty one if nothing has been studied yet today.
  final StudyDay today;

  bool get hasActivity => totalCards > 0 || totalQuizzes > 0;

  /// Builds the rollup from raw daily rows.
  ///
  /// [now] is passed in rather than read from the clock so the result is
  /// testable. Streak counts back from today; a day is "studied" if either
  /// counter is positive.
  factory StudyProgress.fromDays(
    List<StudyDay> allDays, {
    required DateTime now,
  }) {
    final byDate = <DateTime, StudyDay>{
      for (final d in allDays) _dateOnly(d.day): d,
    };

    final todayKey = _dateOnly(now);
    final today = byDate[todayKey] ?? StudyDay(day: todayKey);

    // Current streak: walk backward from today while each day was studied.
    // Start from yesterday if today has no activity yet, so a streak is not
    // shown as broken just because the student has not studied *yet* today.
    var current = 0;
    var cursor = todayKey;
    if (!(byDate[todayKey]?.studied ?? false)) {
      cursor = _dateOnly(todayKey.subtract(const Duration(days: 1)));
    }
    while (byDate[cursor]?.studied ?? false) {
      current++;
      cursor = _dateOnly(cursor.subtract(const Duration(days: 1)));
    }

    // Longest streak: scan the studied days in date order.
    final studiedDates = byDate.values
        .where((d) => d.studied)
        .map((d) => _dateOnly(d.day))
        .toList()
      ..sort();
    var longest = 0;
    var run = 0;
    DateTime? prev;
    for (final date in studiedDates) {
      if (prev != null &&
          date.difference(prev).inDays == 1) {
        run++;
      } else {
        run = 1;
      }
      if (run > longest) longest = run;
      prev = date;
    }

    var totalCards = 0;
    var totalQuizzes = 0;
    int? bestQuiz;
    for (final d in allDays) {
      totalCards += d.cardsReviewed;
      totalQuizzes += d.quizzesCompleted;
      final b = d.quizBestPercent;
      if (b != null && (bestQuiz == null || b > bestQuiz)) bestQuiz = b;
    }

    final sortedDays = allDays.toList()
      ..sort((a, b) => a.day.compareTo(b.day));

    return StudyProgress(
      days: sortedDays,
      currentStreak: current,
      longestStreak: longest,
      totalCards: totalCards,
      totalQuizzes: totalQuizzes,
      bestQuizPercent: bestQuiz,
      today: today,
    );
  }

  static StudyProgress empty(DateTime now) => StudyProgress(
        days: const [],
        currentStreak: 0,
        longestStreak: 0,
        totalCards: 0,
        totalQuizzes: 0,
        bestQuizPercent: null,
        today: StudyDay(day: _dateOnly(now)),
      );

  static DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);
}
