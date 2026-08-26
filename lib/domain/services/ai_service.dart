import 'package:flutter/foundation.dart';

import '../models/quiz_difficulty.dart';

/// One card as produced by a generator, before it becomes a [Flashcard] with
/// scheduling state.
@immutable
class GeneratedCard {
  const GeneratedCard({
    required this.question,
    required this.answer,
    this.hint,
    this.sourceTitle,
  });

  final String question;
  final String answer;
  final String? hint;

  /// Which source this came from, when the generator can attribute it.
  final String? sourceTitle;

  /// Rejects cards that are empty or degenerate. Generators are not trusted
  /// to always return something usable, and a blank card is worse than a
  /// missing one.
  bool get isUsable =>
      question.trim().length >= 8 &&
      answer.trim().isNotEmpty &&
      question.trim() != answer.trim();
}

/// One quiz question as produced by a generator, before it gets an id and a
/// place in a quiz.
@immutable
class GeneratedQuestion {
  const GeneratedQuestion({
    required this.prompt,
    required this.options,
    required this.correctIndex,
    this.explanation,
    this.sourceTitle,
  });

  final String prompt;

  /// Answer choices. Two entries means a true/false question.
  final List<String> options;

  final int correctIndex;
  final String? explanation;
  final String? sourceTitle;

  /// Rejects questions that cannot be answered as posed: too few choices, a
  /// blank choice, an out-of-range answer, or duplicate options that make more
  /// than one answer defensible.
  bool get isUsable {
    if (prompt.trim().length < 8) return false;
    if (options.length < 2) return false;
    if (options.any((o) => o.trim().isEmpty)) return false;
    if (correctIndex < 0 || correctIndex >= options.length) return false;
    final unique = options.map((o) => o.trim().toLowerCase()).toSet();
    return unique.length == options.length;
  }
}

/// One spoken chunk of a generated audio script.
@immutable
class GeneratedSegment {
  const GeneratedSegment({required this.text, this.label});

  final String text;

  /// Optional section name, e.g. "Why it matters".
  final String? label;

  /// Long segments make skipping useless and stall text-to-speech engines,
  /// which cap utterance length; very short ones are usually stray headings.
  bool get isUsable {
    final trimmed = text.trim();
    return trimmed.length >= 20 && trimmed.length <= 1200;
  }
}

/// One past turn of a tutor conversation, passed back so follow-up questions
/// keep their thread.
@immutable
class TutorExchange {
  const TutorExchange({required this.question, required this.answer});

  final String question;
  final String answer;
}

/// Raised when generation fails. The message is written for a student.
class AiException implements Exception {
  const AiException(this.message, {this.isConfigError = false, this.detail});

  final String message;

  /// True when the cause is a missing or rejected API key rather than a
  /// transient failure — the UI offers different remedies for each.
  final bool isConfigError;

  /// Raw technical detail for logs. Never shown to a student.
  final String? detail;

  @override
  String toString() => detail == null ? message : '$message ($detail)';
}

/// Generates study material from source text.
///
/// The single seam between AFRIQ and whatever produces its content. Two
/// implementations exist: a fake one that runs offline with no key, and a
/// Gemini-backed one. Nothing above this interface knows which is in use, so
/// swapping providers — or routing through a server later — changes one line
/// of wiring.
abstract interface class AiService {
  /// Whether this implementation can actually produce real output right now.
  /// False for the fake, and false for Gemini without a configured key.
  bool get isReal;

  /// A short name for the UI, e.g. "Gemini" or "Offline generator".
  String get displayName;

  /// Produces up to [count] cards from [sourceText].
  ///
  /// [subject] and [examLabel] steer difficulty and phrasing towards the
  /// exam the student is actually sitting. [languageCode] is the language the
  /// cards should be written in, which follows the source, not the UI.
  Future<List<GeneratedCard>> generateFlashcards({
    required String sourceText,
    required int count,
    String? subject,
    String? examLabel,
    String languageCode = 'en',
  });

  /// Produces up to [count] multiple-choice questions from [sourceText].
  ///
  /// Multiple choice specifically, because that is the format the concours
  /// actually use. [difficulty] steers how demanding the questions and their
  /// distractors are.
  Future<List<GeneratedQuestion>> generateQuiz({
    required String sourceText,
    required int count,
    String? subject,
    String? examLabel,
    String languageCode = 'en',
    QuizDifficulty difficulty = QuizDifficulty.medium,
  });

  /// Produces a spoken-style script explaining [sourceText], split into
  /// segments the player can navigate.
  ///
  /// [targetMinutes] steers length; the result is approximate.
  Future<List<GeneratedSegment>> generateAudioScript({
    required String sourceText,
    required int targetMinutes,
    String? subject,
    String? examLabel,
    String languageCode = 'en',
  });

  /// Answers a student's [question] using ONLY their [sourceText] — the tutor.
  ///
  /// Grounded on the notebook's own material so it stays on-syllabus and does
  /// not hallucinate; when the material does not cover the question it says so.
  /// [history] carries earlier turns so follow-ups keep context.
  Future<String> answerFromSources({
    required String sourceText,
    required String question,
    List<TutorExchange> history = const [],
    String? subject,
    String? examLabel,
    String languageCode = 'en',
  });

  /// The in-app support bot: answers a [question] about how to use AFRIQ,
  /// grounded in [appInfo] (a written guide to the app). Redirects study-content
  /// questions and human requests rather than guessing.
  Future<String> answerSupport({
    required String appInfo,
    required String question,
    List<TutorExchange> history = const [],
    String languageCode = 'en',
  });
}
