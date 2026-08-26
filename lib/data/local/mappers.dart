import 'dart:convert';

import 'package:drift/drift.dart' show Value;

import '../../domain/models/audio_overview.dart';
import '../../domain/models/deck.dart';
import '../../domain/models/flashcard.dart';
import '../../domain/models/notebook.dart';
import '../../domain/models/quiz.dart';
import '../../domain/models/quiz_question.dart';
import '../../domain/models/source.dart';
import 'database.dart';

/// Translation between Drift row classes and the domain models.
///
/// Keeping this in one place is what lets the storage layer be swapped for
/// Supabase later: the rest of the app only ever sees [Notebook] and [Source],
/// never a Drift row.
extension NotebookRowMapper on NotebookRow {
  Notebook toDomain({int sourceCount = 0, int readySourceCount = 0}) {
    return Notebook(
      id: id,
      title: title,
      description: description,
      subject: subject,
      // The Drift `exam_track` column holds the exam type's wire.
      examType: examTrack,
      languageCode: languageCode,
      archived: archived,
      sourceCount: sourceCount,
      readySourceCount: readySourceCount,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}

extension NotebookDomainMapper on Notebook {
  NotebooksCompanion toCompanion() {
    return NotebooksCompanion.insert(
      id: id,
      title: title,
      description: Value(description),
      subject: Value(subject),
      // Persist the raw wire (a custom type's id, or the enum's wire) so custom
      // exams are not flattened to the enum on save.
      examTrack: Value(examType),
      languageCode: Value(languageCode),
      archived: Value(archived),
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}

extension SourceRowMapper on SourceRow {
  Source toDomain() {
    return Source(
      id: id,
      notebookId: notebookId,
      title: title,
      kind: SourceKind.fromWire(kind),
      status: SourceStatus.fromWire(status),
      storagePath: storagePath,
      url: url,
      mimeType: mimeType,
      sizeBytes: sizeBytes,
      charCount: charCount,
      errorMessage: errorMessage,
      languageCode: languageCode,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}

extension SourceDomainMapper on Source {
  SourcesCompanion toCompanion() {
    return SourcesCompanion.insert(
      id: id,
      notebookId: notebookId,
      title: title,
      kind: kind.wireName,
      status: status.wireName,
      storagePath: Value(storagePath),
      url: Value(url),
      mimeType: Value(mimeType),
      sizeBytes: Value(sizeBytes),
      charCount: Value(charCount),
      errorMessage: Value(errorMessage),
      languageCode: Value(languageCode),
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}

extension DeckRowMapper on DeckRow {
  Deck toDomain({int cardCount = 0, int dueCount = 0, int newCount = 0}) {
    return Deck(
      id: id,
      notebookId: notebookId,
      title: title,
      generatedBy: generatedBy,
      languageCode: languageCode,
      cardCount: cardCount,
      dueCount: dueCount,
      newCount: newCount,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}

extension DeckDomainMapper on Deck {
  DecksCompanion toCompanion() {
    return DecksCompanion.insert(
      id: id,
      notebookId: notebookId,
      title: title,
      generatedBy: Value(generatedBy),
      languageCode: Value(languageCode),
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}

extension FlashcardRowMapper on FlashcardRow {
  Flashcard toDomain() {
    return Flashcard(
      id: id,
      deckId: deckId,
      notebookId: notebookId,
      question: question,
      answer: answer,
      hint: hint,
      sourceTitle: sourceTitle,
      repetitions: repetitions,
      intervalDays: intervalDays,
      easeFactor: easeFactor,
      dueAt: dueAt,
      lastReviewedAt: lastReviewedAt,
      lapses: lapses,
      suspended: suspended,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}

extension FlashcardDomainMapper on Flashcard {
  FlashcardsCompanion toCompanion() {
    return FlashcardsCompanion.insert(
      id: id,
      deckId: deckId,
      notebookId: notebookId,
      question: question,
      answer: answer,
      hint: Value(hint),
      sourceTitle: Value(sourceTitle),
      repetitions: Value(repetitions),
      intervalDays: Value(intervalDays),
      easeFactor: Value(easeFactor),
      dueAt: Value(dueAt),
      lastReviewedAt: Value(lastReviewedAt),
      lapses: Value(lapses),
      suspended: Value(suspended),
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}

extension QuizRowMapper on QuizRow {
  Quiz toDomain({
    int questionCount = 0,
    int attemptCount = 0,
    int? bestScorePercent,
    int? lastScorePercent,
  }) {
    return Quiz(
      id: id,
      notebookId: notebookId,
      title: title,
      generatedBy: generatedBy,
      languageCode: languageCode,
      questionCount: questionCount,
      attemptCount: attemptCount,
      bestScorePercent: bestScorePercent,
      lastScorePercent: lastScorePercent,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}

extension QuizDomainMapper on Quiz {
  QuizzesCompanion toCompanion() {
    return QuizzesCompanion.insert(
      id: id,
      notebookId: notebookId,
      title: title,
      generatedBy: Value(generatedBy),
      languageCode: Value(languageCode),
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}

extension QuizQuestionRowMapper on QuizQuestionRow {
  QuizQuestion toDomain() {
    // Options are stored as a JSON array. A corrupt value must not crash the
    // whole quiz screen, so fall back to no options and let isWellFormed
    // filter the question out.
    List<String> options;
    try {
      final decoded = jsonDecode(optionsJson);
      options = decoded is List ? decoded.whereType<String>().toList() : const [];
    } on FormatException {
      options = const [];
    }

    return QuizQuestion(
      id: id,
      quizId: quizId,
      notebookId: notebookId,
      prompt: prompt,
      type: QuestionType.fromWire(type),
      options: options,
      correctIndex: correctIndex,
      correctText: correctText,
      explanation: explanation,
      sourceTitle: sourceTitle,
      position: position,
      timesAsked: timesAsked,
      timesCorrect: timesCorrect,
      createdAt: createdAt,
    );
  }
}

extension QuizQuestionDomainMapper on QuizQuestion {
  QuizQuestionsCompanion toCompanion() {
    return QuizQuestionsCompanion.insert(
      id: id,
      quizId: quizId,
      notebookId: notebookId,
      prompt: prompt,
      type: type.wireName,
      optionsJson: Value(jsonEncode(options)),
      correctIndex: Value(correctIndex),
      correctText: Value(correctText),
      explanation: Value(explanation),
      sourceTitle: Value(sourceTitle),
      position: Value(position),
      timesAsked: Value(timesAsked),
      timesCorrect: Value(timesCorrect),
      createdAt: createdAt,
    );
  }
}

extension QuizAttemptRowMapper on QuizAttemptRow {
  QuizAttempt toDomain() {
    return QuizAttempt(
      id: id,
      quizId: quizId,
      correctCount: correctCount,
      totalCount: totalCount,
      startedAt: startedAt,
      completedAt: completedAt,
    );
  }
}

extension QuizAttemptDomainMapper on QuizAttempt {
  QuizAttemptsCompanion toCompanion() {
    return QuizAttemptsCompanion.insert(
      id: id,
      quizId: quizId,
      correctCount: correctCount,
      totalCount: totalCount,
      startedAt: startedAt,
      completedAt: Value(completedAt),
    );
  }
}

extension AudioOverviewRowMapper on AudioOverviewRow {
  AudioOverview toDomain({List<AudioSegment> segments = const []}) {
    return AudioOverview(
      id: id,
      notebookId: notebookId,
      title: title,
      generatedBy: generatedBy,
      languageCode: languageCode,
      segments: segments,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}

extension AudioOverviewDomainMapper on AudioOverview {
  AudioOverviewsCompanion toCompanion() {
    return AudioOverviewsCompanion.insert(
      id: id,
      notebookId: notebookId,
      title: title,
      generatedBy: Value(generatedBy),
      languageCode: Value(languageCode),
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}

extension AudioSegmentRowMapper on AudioSegmentRow {
  AudioSegment toDomain() {
    return AudioSegment(
      id: id,
      overviewId: overviewId,
      position: position,
      text: content,
      label: label,
    );
  }
}

extension AudioSegmentDomainMapper on AudioSegment {
  AudioSegmentsCompanion toCompanion() {
    return AudioSegmentsCompanion.insert(
      id: id,
      overviewId: overviewId,
      position: position,
      content: text,
      label: Value(label),
    );
  }
}
