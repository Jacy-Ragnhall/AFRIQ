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
    return last >= best && attemptCount > 1;
  }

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
