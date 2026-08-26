import 'package:flutter/foundation.dart';

/// A generated set of quiz questions.
@immutable
class Quiz {
  const Quiz({
    required this.id,
    required this.notebookId,
    required this.title,
    required this.createdAt,
    required this.updatedAt,
    this.generatedBy,
    this.languageCode = 'en',
    this.questionCount = 0,
    this.attemptCount = 0,
    this.bestScorePercent,
    this.lastScorePercent,
  });

  final String id;
  final String notebookId;
  final String title;

  /// Which generator produced it, so a weak quiz can be traced to the
  /// offline fallback rather than blamed on the material.
  final String? generatedBy;

  final String languageCode;

  /// Denormalised, computed per query.
  final int questionCount;
  final int attemptCount;

  /// Best and most recent scores, as whole percentages. Null until attempted.
  final int? bestScorePercent;
  final int? lastScorePercent;

  final DateTime createdAt;
  final DateTime updatedAt;

  bool get hasBeenAttempted => attemptCount > 0;

  bool get isOfflineGenerated => generatedBy == 'Offline generator';

  /// Whether the most recent attempt beat the previous best — the signal the
  /// UI uses to say "your best yet".
  bool get improvedLastAttempt {
    final last = lastScorePercent;
    final best = bestScorePercent;
    if (last == null || best == null) return false;
    // On the first attempt last == best trivially, so require a second attempt
    // before claiming an improvement — otherwise every new quiz brags.
    return last >= best && attemptCount > 1;
  }

  /// Copies with a few mutable fields overridden.
  ///
  /// Identity and provenance (id, notebookId, generatedBy, languageCode,
  /// createdAt) are intentionally not parameters — they never change once a
  /// quiz exists, so they are always carried straight through.
  Quiz copyWith({
    String? title,
    int? questionCount,
    int? attemptCount,
    int? bestScorePercent,
    int? lastScorePercent,
    DateTime? updatedAt,
  }) {
    return Quiz(
      id: id,
      notebookId: notebookId,
      title: title ?? this.title,
      generatedBy: generatedBy,
      languageCode: languageCode,
      questionCount: questionCount ?? this.questionCount,
      attemptCount: attemptCount ?? this.attemptCount,
      bestScorePercent: bestScorePercent ?? this.bestScorePercent,
      lastScorePercent: lastScorePercent ?? this.lastScorePercent,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  // Equality covers only the fields a list row actually renders, so the UI
  // rebuilds when a score or count changes but not on churn in, say, updatedAt.
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Quiz &&
          other.id == id &&
          other.title == title &&
          other.questionCount == questionCount &&
          other.attemptCount == attemptCount &&
          other.bestScorePercent == bestScorePercent;

  @override
  int get hashCode =>
      Object.hash(id, title, questionCount, attemptCount, bestScorePercent);
}

/// One completed run through a quiz.
@immutable
class QuizAttempt {
  const QuizAttempt({
    required this.id,
    required this.quizId,
    required this.correctCount,
    required this.totalCount,
    required this.startedAt,
    this.completedAt,
  });

  final String id;
  final String quizId;
  final int correctCount;
  final int totalCount;
  final DateTime startedAt;
  final DateTime? completedAt;

  int get scorePercent =>
      totalCount == 0 ? 0 : ((correctCount / totalCount) * 100).round();

  bool get isComplete => completedAt != null;

  /// GCE and concours pass marks vary, but 50% is the common threshold and a
  /// useful line for a student to aim past.
  bool get isPass => scorePercent >= 50;
}

/// One completed attempt with the quiz it belongs to, for the progress list.
///
/// Joins an attempt to its quiz title and subject so the progress screen can
/// show which quiz was taken, not just that a quiz happened.
@immutable
class QuizAttemptSummary {
  const QuizAttemptSummary({
    required this.quizId,
    required this.quizTitle,
    required this.correctCount,
    required this.totalCount,
    required this.takenAt,
    this.subject,
  });

  final String quizId;
  final String quizTitle;
  final String? subject;
  final int correctCount;
  final int totalCount;
  final DateTime takenAt;

  int get scorePercent =>
      totalCount == 0 ? 0 : ((correctCount / totalCount) * 100).round();

  bool get isPass => scorePercent >= 50;
}
