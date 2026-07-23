import 'package:flutter/foundation.dart';

import 'exam_track.dart';

/// An official past examination paper, curated by an admin.
///
/// Distinct from a student's own [Notebook] sources: papers are published
/// centrally, identical for everyone, and read-only to students. Until the
/// backend exists they are seeded on device — see `PastPaperSeed`.
@immutable
class PastPaper {
  const PastPaper({
    required this.id,
    required this.examTrack,
    required this.subject,
    required this.year,
    required this.paperNumber,
    required this.questionCount,
    this.languageCode = 'en',
    this.isDemo = false,
  });

  final String id;
  final ExamTrack examTrack;
  final String subject;
  final int year;

  /// GCE subjects are split across Paper 1 (usually MCQ) and Paper 2 (essay
  /// or structured), which students revise separately.
  final int paperNumber;

  final int questionCount;
  final String languageCode;

  /// Marks sample content shipped for demonstration, so it is never mistaken
  /// for a real past paper.
  final bool isDemo;

  String get title => '$subject $year';

  String get paperLabel => 'Paper $paperNumber';

  /// "GCE O/L · Paper 1 · 2023"
  String get subtitle =>
      '${examTrack.shortLabel} · $paperLabel · $year';
}

/// A question within a past paper, with its official answer.
@immutable
class PastPaperQuestion {
  const PastPaperQuestion({
    required this.id,
    required this.paperId,
    required this.number,
    required this.prompt,
    required this.options,
    required this.correctIndex,
    this.explanation,
    this.marks = 1,
  });

  final String id;
  final String paperId;

  /// Question number as printed on the paper.
  final int number;

  final String prompt;
  final List<String> options;
  final int correctIndex;

  /// The examiner's reasoning. This is the part that actually teaches.
  final String? explanation;

  final int marks;

  String get correctAnswer =>
      correctIndex >= 0 && correctIndex < options.length
          ? options[correctIndex]
          : '';

  /// Option letter as printed, e.g. "C".
  String letterFor(int index) => String.fromCharCode(65 + index);

  bool get isWellFormed =>
      prompt.trim().length >= 8 &&
      options.length >= 2 &&
      correctIndex >= 0 &&
      correctIndex < options.length;
}
