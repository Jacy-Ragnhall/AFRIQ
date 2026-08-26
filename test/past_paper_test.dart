import 'package:afriq/domain/models/past_paper.dart';
import 'package:afriq/domain/repositories/past_paper_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('PastPaper.fromRow', () {
    Map<String, dynamic> row({
      Object? id = 'p1',
      Object? subject = 'Biology',
      Object? year = 2023,
      Object? examTrack = 'gce_o',
    }) =>
        {
          'id': id,
          'exam_track': examTrack,
          'subject': subject,
          'year': year,
          'paper_number': 1,
          'language_code': 'en',
        };

    test('parses a well-formed row', () {
      final paper = PastPaper.fromRow(row(), questionCount: 5);
      expect(paper, isNotNull);
      expect(paper!.subject, 'Biology');
      expect(paper.year, 2023);
      expect(paper.examType, 'gce_o');
      expect(paper.questionCount, 5);
    });

    test('returns null rather than throwing on a row missing its id', () {
      expect(PastPaper.fromRow(row(id: null)), isNull);
      expect(PastPaper.fromRow(row(subject: null)), isNull);
    });

    // Postgres returns integers, but a proxy or a JSON round-trip can turn
    // them into strings. One bad row must not take down the whole list.
    test('accepts a year sent as a string', () {
      final paper = PastPaper.fromRow(row(year: '2019'));
      expect(paper?.year, 2019);
    });

    test('keeps the stored exam wire, defaulting to "other" when missing', () {
      // A custom exam type added by an admin is preserved as-is…
      expect(
        PastPaper.fromRow(row(examTrack: 'new_concours'))?.examType,
        'new_concours',
      );
      // …and a missing exam type falls back to the default.
      expect(PastPaper.fromRow(row(examTrack: null))?.examType, 'other');
    });

    test('builds a readable subtitle and title', () {
      final paper = PastPaper.fromRow(row())!;
      expect(paper.title, 'Biology 2023');
      expect(paper.subtitle, contains('2023'));
      expect(paper.subtitle, contains('Paper 1'));
    });
  });

  group('PastPaperQuestion.fromRow', () {
    Map<String, dynamic> row({
      Object? options = const ['Yaounde', 'Douala', 'Bamenda', 'Garoua'],
      Object? correctIndex = 0,
      Object? prompt = 'What is the capital of Cameroon?',
    }) =>
        {
          'id': 'q1',
          'paper_id': 'p1',
          'number': 1,
          'prompt': prompt,
          'options': options,
          'correct_index': correctIndex,
          'explanation': 'Because it is.',
          'marks': 1,
        };

    test('parses a well-formed row', () {
      final q = PastPaperQuestion.fromRow(row());
      expect(q, isNotNull);
      expect(q!.options, hasLength(4));
      expect(q.correctAnswer, 'Yaounde');
      expect(q.isWellFormed, isTrue);
    });

    // jsonb usually arrives decoded, but can arrive as an encoded string.
    test('accepts options sent as a JSON string', () {
      final q = PastPaperQuestion.fromRow(row(options: '["A","B","C"]'));
      expect(q?.options, ['A', 'B', 'C']);
    });

    test('accepts a correct index sent as a string', () {
      final q = PastPaperQuestion.fromRow(row(correctIndex: '2'));
      expect(q?.correctIndex, 2);
      expect(q?.correctAnswer, 'Bamenda');
    });

    test('survives options that are not a list at all', () {
      final q = PastPaperQuestion.fromRow(row(options: 42));
      expect(q, isNotNull);
      expect(q!.options, isEmpty);
      // Unanswerable, so the UI filters it out rather than showing it.
      expect(q.isWellFormed, isFalse);
    });

    test('returns null when the row has no usable prompt', () {
      expect(PastPaperQuestion.fromRow(row(prompt: null)), isNull);
    });

    test('rejects an out-of-range answer index', () {
      final q = PastPaperQuestion.fromRow(row(correctIndex: 9));
      expect(q?.isWellFormed, isFalse);
      expect(q?.correctAnswer, isEmpty);
    });

    test('labels options with printed letters', () {
      final q = PastPaperQuestion.fromRow(row())!;
      expect(q.letterFor(0), 'A');
      expect(q.letterFor(3), 'D');
    });
  });

  group('PaperResult', () {
    test('a cached result is flagged stale so the UI can say so', () {
      const result = PaperResult<PastPaper>(
        items: [],
        source: PaperSource.cached,
      );
      expect(result.isStale, isTrue);
    });

    test('a live result is not stale', () {
      const result = PaperResult<PastPaper>(
        items: [],
        source: PaperSource.live,
      );
      expect(result.isStale, isFalse);
      expect(result.isEmpty, isTrue);
    });
  });
}
