import 'package:flutter/foundation.dart';

/// The question formats AFRIQ generates.
///
/// Multiple choice leads deliberately: Cameroonian concours (ENS, ENAM, ENSP,
/// FMSB) are dominated by MCQ papers, so practising that format is practising
/// the real exam.
enum QuestionType {
  multipleChoice('mcq', 'Multiple choice'),
  trueFalse('true_false', 'True or false'),

  /// Auto-grading free text punishes correct answers that are worded
  /// differently, so these are self-marked â€” the same honest bargain
  /// flashcards make.
  shortAnswer('short', 'Short answer');

  const QuestionType(this.wireName, this.label);

  final String wireName;
  final String label;

  static QuestionType fromWire(String value) =>
      QuestionType.values.firstWhere(
        (t) => t.wireName == value,
        orElse: () => QuestionType.multipleChoice,
      );

  /// Whether AFRIQ can mark this itself.
  bool get isAutoGraded => this != shortAnswer;
}

/// A single quiz question.
@immutable
class QuizQuestion {
  const QuizQuestion({
    required this.id,
    required this.quizId,
    required this.notebookId,
    required this.prompt,
    required this.type,
    required this.options,
    required this.correctIndex,
    required this.position,
    required this.createdAt,
    this.correctText,
    this.explanation,
    this.sourceTitle,
    this.timesAsked = 0,
    this.timesCorrect = 0,
  });

  final String id;
  final String quizId;
  final String notebookId;

  final String prompt;
  final QuestionType type;

  /// Answer choices. Empty for [QuestionType.shortAnswer].
  final List<String> options;

  /// Index into [options] of the correct choice. -1 for short answer.
  final int correctIndex;

  /// The expected answer for short-answer questions, shown when the student
  /// self-marks.
  final String? correctText;

  /// Why the answer is right. The most valuable part of a wrong answer.
  final String? explanation;

  final String? sourceTitle;

  /// Order within the quiz, so questions are asked as generated.
  final int position;

  // --- Performance, for weak-spot detection ----------------------------

  final int timesAsked;
  final int timesCorrect;

  final DateTime createdAt;

  /// The correct option text, or the expected free-text answer.
  String get correctAnswer {
    if (type == QuestionType.shortAnswer) return correctText ?? '';
    if (correctIndex < 0 || correctIndex >= options.length) return '';
    return options[correctIndex];
  }

  bool isCorrectChoice(int index) =>
      type.isAutoGraded && index == correctIndex;

  /// A question answered wrong more often than right, once there is enough
  /// history to mean anything.
  bool get isWeakSpot => timesAsked >= 2 && timesCorrect * 2 < timesAsked;

  /// Guards against a generator returning a broken question â€” a missing
  /// option or an out-of-range answer index would be unanswerable.
  bool get isWellFormed {
    if (prompt.trim().length < 8) return false;
    if (type == QuestionType.shortAnswer) {
      return (correctText ?? '').trim().isNotEmpty;
    }
    if (options.length < 2) return false;
    if (options.any((o) => o.trim().isEmpty)) return false;
    if (correctIndex < 0 || correctIndex >= options.length) return false;
    // Duplicate options make more than one answer defensible.
    final unique = options.map((o) => o.trim().toLowerCase()).toSet();
    return unique.length == options.length;
  }

  QuizQuestion copyWith({
    int? timesAsked,
    int? timesCorrect,
  }) {
    return QuizQuestion(
      id: id,
      quizId: quizId,
      notebookId: notebookId,
      prompt: prompt,
      type: type,
      options: options,
      correctIndex: correctIndex,
      correctText: correctText,
      explanation: explanation,
      sourceTitle: sourceTitle,
      position: position,
      timesAsked: timesAsked ?? this.timesAsked,
      timesCorrect: timesCorrect ?? this.timesCorrect,
      createdAt: createdAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is QuizQuestion &&
          other.id == id &&
          other.timesAsked == timesAsked &&
          other.timesCorrect == timesCorrect;

  @override
  int get hashCode => Object.hash(id, timesAsked, timesCorrect);
}
