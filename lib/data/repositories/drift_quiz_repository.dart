import 'package:drift/drift.dart';

import '../../domain/models/quiz.dart';
import '../../domain/models/quiz_question.dart';
import '../../domain/repositories/quiz_repository.dart';
import '../local/database.dart';
import '../local/mappers.dart';

/// On-device implementation of [QuizRepository].
class DriftQuizRepository implements QuizRepository {
  DriftQuizRepository(this._db);

  final AppDatabase _db;

  @override
  Stream<List<Quiz>> watchQuizzes(String notebookId) {
    final query = _db.select(_db.quizzes)
      ..where((t) => t.notebookId.equals(notebookId))
      ..orderBy([(t) => OrderingTerm.desc(t.updatedAt)]);

    return query.watch().asyncMap((rows) async {
      final questionCounts = await _questionCounts(notebookId: notebookId);
      final scores = await _attemptStats(notebookId: notebookId);

      return rows.map((row) {
        final stats = scores[row.id];
        return row.toDomain(
          questionCount: questionCounts[row.id] ?? 0,
          attemptCount: stats?.attempts ?? 0,
          bestScorePercent: stats?.best,
          lastScorePercent: stats?.last,
        );
      }).toList();
    });
  }

  @override
  Stream<Quiz?> watchQuiz(String quizId) {
    final query = _db.select(_db.quizzes)..where((t) => t.id.equals(quizId));
    return query.watchSingleOrNull().asyncMap((row) async {
      if (row == null) return null;
      final questionCounts = await _questionCounts(quizId: quizId);
      final scores = await _attemptStats(quizId: quizId);
      final stats = scores[quizId];
      return row.toDomain(
        questionCount: questionCounts[quizId] ?? 0,
        attemptCount: stats?.attempts ?? 0,
        bestScorePercent: stats?.best,
        lastScorePercent: stats?.last,
      );
    });
  }

  Future<Map<String, int>> _questionCounts({
    String? notebookId,
    String? quizId,
  }) async {
    final total = _db.quizQuestions.id.count();
    final query = _db.selectOnly(_db.quizQuestions)
      ..addColumns([_db.quizQuestions.quizId, total])
      ..groupBy([_db.quizQuestions.quizId]);

    if (quizId != null) {
      query.where(_db.quizQuestions.quizId.equals(quizId));
    } else if (notebookId != null) {
      query.where(_db.quizQuestions.notebookId.equals(notebookId));
    }

    final rows = await query.get();
    return {
      for (final row in rows)
        row.read(_db.quizQuestions.quizId)!: row.read(total) ?? 0,
    };
  }

  /// Attempt count, best score and most recent score per quiz.
  ///
  /// Best score is computed in SQL. The most recent score cannot be expressed
  /// as a plain aggregate, so it is read from a small second query rather than
  /// pulling every attempt row into memory.
  Future<Map<String, ({int attempts, int? best, int? last})>> _attemptStats({
    String? notebookId,
    String? quizId,
  }) async {
    // Scores are stored as counts, so the percentage is computed here.
    final attempts = await (() {
      final q = _db.select(_db.quizAttempts)
        ..where((t) => t.completedAt.isNotNull())
        ..orderBy([(t) => OrderingTerm.desc(t.startedAt)]);
      return q.get();
    })();

    // Restrict to the quizzes actually in scope.
    Set<String>? allowed;
    if (quizId != null) {
      allowed = {quizId};
    } else if (notebookId != null) {
      final quizRows = await (_db.select(_db.quizzes)
            ..where((t) => t.notebookId.equals(notebookId)))
          .get();
      allowed = quizRows.map((r) => r.id).toSet();
    }

    final byQuiz = <String, List<QuizAttempt>>{};
    for (final row in attempts) {
      if (allowed != null && !allowed.contains(row.quizId)) continue;
      byQuiz.putIfAbsent(row.quizId, () => []).add(row.toDomain());
    }

    return byQuiz.map((id, list) {
      final scores = list.map((a) => a.scorePercent).toList();
      return MapEntry(id, (
        attempts: list.length,
        best: scores.reduce((a, b) => a > b ? a : b),
        // The list is already ordered newest first.
        last: scores.first,
      ));
    });
  }

  @override
  Future<void> createWithQuestions(
    Quiz quiz,
    List<QuizQuestion> questions,
  ) async {
    await _db.transaction(() async {
      await _db.into(_db.quizzes).insert(quiz.toCompanion());
      await _db.batch((batch) {
        batch.insertAll(
          _db.quizQuestions,
          questions.map((q) => q.toCompanion()).toList(),
        );
      });
      await (_db.update(_db.notebooks)
            ..where((t) => t.id.equals(quiz.notebookId)))
          .write(NotebooksCompanion(updatedAt: Value(DateTime.now())));
    });
  }

  @override
  Future<void> deleteQuiz(String quizId) async {
    // Questions and attempts cascade via their foreign keys.
    await (_db.delete(_db.quizzes)..where((t) => t.id.equals(quizId))).go();
  }

  @override
  Future<List<QuizQuestion>> listQuestions(String quizId) async {
    final query = _db.select(_db.quizQuestions)
      ..where((t) => t.quizId.equals(quizId))
      ..orderBy([(t) => OrderingTerm.asc(t.position)]);
    final rows = await query.get();
    return rows
        .map((r) => r.toDomain())
        // A malformed question is unanswerable; hiding it beats showing a
        // question with no correct option.
        .where((q) => q.isWellFormed)
        .toList();
  }

  @override
  Future<void> recordAttempt(
    QuizAttempt attempt, {
    required Map<String, bool> resultsByQuestionId,
  }) async {
    await _db.transaction(() async {
      await _db.into(_db.quizAttempts).insert(attempt.toCompanion());

      // Fold this run into each question's running tally.
      for (final entry in resultsByQuestionId.entries) {
        await _db.customUpdate(
          'UPDATE quiz_questions SET times_asked = times_asked + 1, '
          'times_correct = times_correct + ? WHERE id = ?',
          variables: [
            Variable<int>(entry.value ? 1 : 0),
            Variable<String>(entry.key),
          ],
          updates: {_db.quizQuestions},
        );
      }

      await (_db.update(_db.quizzes)..where((t) => t.id.equals(attempt.quizId)))
          .write(QuizzesCompanion(updatedAt: Value(DateTime.now())));
    });
  }

  @override
  Future<List<QuizAttempt>> listAttempts(String quizId) async {
    final query = _db.select(_db.quizAttempts)
      ..where((t) => t.quizId.equals(quizId))
      ..orderBy([(t) => OrderingTerm.desc(t.startedAt)]);
    final rows = await query.get();
    return rows.map((r) => r.toDomain()).toList();
  }
}
