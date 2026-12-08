import 'package:drift/drift.dart';

import '../../domain/models/study_progress.dart';
import '../local/database.dart';

/// Records and reads a student's study progress on device.
///
/// The device is the source of truth for the student's own view — it must work
/// offline — and a separate sync service pushes a summary to Supabase for the
/// parent role and cross-device continuity.
class ProgressRepository {
  ProgressRepository(this._db);

  final AppDatabase _db;

  /// Sentinel used when no one is signed in (degraded / offline-only mode), so
  /// progress is still recorded and later attributable once a user exists.
  static const String localUser = 'local';

  DateTime _today() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  /// Adds [count] reviewed cards to today's total for [userId].
  Future<void> addCardsReviewed(String userId, int count) async {
    if (count <= 0) return;
    await _bump(userId, cards: count);
  }

  /// Records a completed quiz, keeping the best score of the day.
  Future<void> addQuizCompleted(String userId, int scorePercent) async {
    await _bump(userId, quizzes: 1, quizPercent: scorePercent);
  }

  /// Upserts today's row, incrementing counters. Marks the day unsynced so the
  /// sync service knows to push it.
  Future<void> _bump(
    String userId, {
    int cards = 0,
    int quizzes = 0,
    int? quizPercent,
  }) async {
    final day = _today();
    await _db.transaction(() async {
      final existing = await (_db.select(_db.studyDays)
            ..where((t) => t.userId.equals(userId) & t.day.equals(day)))
          .getSingleOrNull();

      // Keep the higher of the stored best and this attempt. The switch is
      // just the null-handling: either side may be absent (no row yet, or a
      // card-only bump with no quiz), and only when both are null is there no
      // best to record.
      final bestQuiz = switch ((existing?.quizBestPercent, quizPercent)) {
        (final int a, final int b) => a > b ? a : b,
        (final int a, null) => a,
        (null, final int b) => b,
        _ => null,
      };

      await _db.into(_db.studyDays).insertOnConflictUpdate(
            StudyDaysCompanion.insert(
              userId: userId,
              day: day,
              cardsReviewed:
                  Value((existing?.cardsReviewed ?? 0) + cards),
              quizzesCompleted:
                  Value((existing?.quizzesCompleted ?? 0) + quizzes),
              quizBestPercent: Value(bestQuiz),
              synced: const Value(false),
              updatedAt: DateTime.now(),
            ),
          );
    });
  }

  /// Live progress rollup for [userId].
  Stream<StudyProgress> watchProgress(String userId) {
    final query = _db.select(_db.studyDays)
      ..where((t) => t.userId.equals(userId))
      ..orderBy([(t) => OrderingTerm.asc(t.day)]);
    return query.watch().map((rows) {
      final days = rows.map(_toDomain).toList();
      return StudyProgress.fromDays(days, now: DateTime.now());
    });
  }

  /// Days that have not been pushed to the server yet.
  Future<List<StudyDayRow>> unsyncedDays(String userId) {
    final query = _db.select(_db.studyDays)
      ..where((t) => t.userId.equals(userId) & t.synced.equals(false));
    return query.get();
  }

  /// Marks the given days as synced after a successful push.
  Future<void> markSynced(String userId, List<DateTime> days) async {
    if (days.isEmpty) return;
    await (_db.update(_db.studyDays)
          ..where((t) => t.userId.equals(userId) & t.day.isIn(days)))
        .write(const StudyDaysCompanion(synced: Value(true)));
  }

  StudyDay _toDomain(StudyDayRow row) => StudyDay(
        day: row.day,
        cardsReviewed: row.cardsReviewed,
        quizzesCompleted: row.quizzesCompleted,
        quizBestPercent: row.quizBestPercent,
      );
}
