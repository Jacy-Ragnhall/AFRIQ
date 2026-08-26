import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'exam_type.dart';

/// An official past examination paper, curated by an admin.
///
/// Distinct from a student's own notebook sources: papers are published
/// centrally in Supabase, are identical for everyone, and are read-only to
/// students. They are cached on device after the first fetch.
@immutable
class PastPaper {
  const PastPaper({
    required this.id,
    required this.examType,
    required this.subject,
    required this.year,
    required this.paperNumber,
    required this.questionCount,
    this.languageCode = 'en',
    this.published = true,
    this.pdfPath,
  });

  /// Builds a paper from a Supabase row.
  ///
  /// Tolerant of missing or wrongly typed fields: a single malformed row must
  /// not take down the whole list. Returns null when the row cannot be read.
  static PastPaper? fromRow(Map<String, dynamic> row, {int questionCount = 0}) {
    final id = row['id'];
    final subject = row['subject'];
    final year = row['year'];
    if (id is! String || subject is! String) return null;

    return PastPaper(
      id: id,
      examType: row['exam_track']?.toString() ?? 'other',
      subject: subject,
      year: year is int ? year : int.tryParse('$year') ?? 0,
      paperNumber: row['paper_number'] is int ? row['paper_number'] as int : 1,
      questionCount: questionCount,
      languageCode: row['language_code']?.toString() ?? 'en',
      // Students only ever receive published papers (enforced by RLS), so this
      // defaults true; the admin list reads the real flag to show drafts.
      published: row['published'] is bool ? row['published'] as bool : true,
      pdfPath: (row['pdf_path'] as String?)?.trim().isNotEmpty ?? false
          ? (row['pdf_path'] as String).trim()
          : null,
    );
  }

  final String id;

  /// The examination type, stored as its wire (`gce_o`, `ens`, or a custom one).
  /// Resolve its label via [ExamTypeRegistry].
  final String examType;

  final String subject;
  final int year;

  /// GCE subjects are split across Paper 1 (usually MCQ) and Paper 2 (essay
  /// or structured), which students revise separately.
  final int paperNumber;

  final int questionCount;
  final String languageCode;

  /// Whether students can see it. Drafts are admin-only until published.
  final bool published;

  /// Storage path of the attached PDF, or null. This is a path inside the
  /// `paper-pdfs` bucket, not a full URL.
  final String? pdfPath;

  bool get hasPdf => pdfPath != null;

  bool get hasQuestions => questionCount > 0;

  /// A paper needs *some* content — questions or a PDF — before it is worth
  /// publishing.
  bool get isPublishable => hasQuestions || hasPdf;

  String get title => '$subject $year';

  String get paperLabel => 'Paper $paperNumber';

  /// "GCE O/L · Paper 1 · 2023" — the exam label resolves through the registry
  /// so custom, admin-added exams show their real name.
  String get subtitle =>
      '${ExamTypeRegistry.shortLabelFor(examType)} · $paperLabel · $year';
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

  /// Builds a question from a Supabase row, tolerating bad data.
  ///
  /// Options arrive as a JSON array. A row whose options cannot be read is
  /// returned with an empty list, which [isWellFormed] then rejects — better
  /// than surfacing an unanswerable question.
  static PastPaperQuestion? fromRow(Map<String, dynamic> row) {
    final id = row['id'];
    final paperId = row['paper_id'];
    final prompt = row['prompt'];
    if (id is! String || paperId is! String || prompt is! String) return null;

    final rawOptions = row['options'];
    final options = switch (rawOptions) {
      final List<dynamic> list => list.map((o) => '$o').toList(),
      final String encoded => switch (jsonDecode(encoded)) {
          final List<dynamic> list => list.map((o) => '$o').toList(),
          _ => const <String>[],
        },
      _ => const <String>[],
    };

    final number = row['number'];
    final correctIndex = row['correct_index'];

    return PastPaperQuestion(
      id: id,
      paperId: paperId,
      number: number is int ? number : int.tryParse('$number') ?? 0,
      prompt: prompt,
      options: options,
      correctIndex:
          correctIndex is int ? correctIndex : int.tryParse('$correctIndex') ?? -1,
      explanation: row['explanation']?.toString(),
      marks: row['marks'] is int ? row['marks'] as int : 1,
    );
  }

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
