import 'package:afriq/data/services/past_paper_seed.dart';
import 'package:afriq/domain/models/exam_track.dart';
import 'package:afriq/domain/models/past_paper.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('seeded past papers', () {
    test('every paper has questions', () {
      for (final paper in PastPaperSeed.papers) {
        expect(
          PastPaperSeed.questionsFor(paper.id),
          isNotEmpty,
          reason: '${paper.id} has no questions',
        );
      }
    });

    // A paper card advertises a question count; if it disagrees with reality
    // the list lies to the student before they even open it.
    test('advertised question count matches the actual questions', () {
      for (final paper in PastPaperSeed.papers) {
        expect(
          PastPaperSeed.questionCountFor(paper.id),
          paper.questionCount,
          reason: '${paper.id} count mismatch',
        );
      }
    });

    test('every question is answerable', () {
      for (final paper in PastPaperSeed.papers) {
        for (final q in PastPaperSeed.questionsFor(paper.id)) {
          expect(q.isWellFormed, isTrue, reason: '${q.id} is malformed');
          expect(
            q.correctIndex,
            inInclusiveRange(0, q.options.length - 1),
            reason: '${q.id} correct index out of range',
          );
        }
      }
    });

    test('no question has duplicate options', () {
      for (final paper in PastPaperSeed.papers) {
        for (final q in PastPaperSeed.questionsFor(paper.id)) {
          final unique =
              q.options.map((o) => o.trim().toLowerCase()).toSet();
          expect(
            unique,
            hasLength(q.options.length),
            reason: '${q.id} has duplicate options',
          );
        }
      }
    });

    test('every question explains its answer', () {
      for (final paper in PastPaperSeed.papers) {
        for (final q in PastPaperSeed.questionsFor(paper.id)) {
          expect(
            q.explanation,
            isNotNull,
            reason: '${q.id} has no explanation',
          );
          expect(q.explanation!.trim().length, greaterThan(20));
        }
      }
    });

    test('questions come back in printed order', () {
      for (final paper in PastPaperSeed.papers) {
        final numbers =
            PastPaperSeed.questionsFor(paper.id).map((q) => q.number).toList();
        final sorted = [...numbers]..sort();
        expect(numbers, sorted, reason: '${paper.id} out of order');
      }
    });

    test('paper ids are unique', () {
      final ids = PastPaperSeed.papers.map((p) => p.id).toList();
      expect(ids.toSet(), hasLength(ids.length));
    });

    test('question ids are unique across the whole bank', () {
      final ids = [
        for (final paper in PastPaperSeed.papers)
          ...PastPaperSeed.questionsFor(paper.id).map((q) => q.id),
      ];
      expect(ids.toSet(), hasLength(ids.length));
    });

    // Sample content must never be presentable as a genuine past paper.
    test('all seeded papers are flagged as demo', () {
      for (final paper in PastPaperSeed.papers) {
        expect(paper.isDemo, isTrue, reason: '${paper.id} not flagged');
      }
    });

    test('covers both GCE and concours tracks', () {
      final tracks = PastPaperSeed.papers.map((p) => p.examTrack).toSet();
      expect(tracks.length, greaterThanOrEqualTo(4));
    });
  });

  group('PastPaper display', () {
    const paper = PastPaper(
      id: 'p1',
      examTrack: ExamTrack.gceOrdinary,
      subject: 'Biology',
      year: 2023,
      paperNumber: 1,
      questionCount: 5,
    );

    test('builds a readable subtitle', () {
      expect(paper.subtitle, contains('2023'));
      expect(paper.subtitle, contains('Paper 1'));
    });

    test('title combines subject and year', () {
      expect(paper.title, 'Biology 2023');
    });
  });

  group('PastPaperQuestion', () {
    const question = PastPaperQuestion(
      id: 'q1',
      paperId: 'p1',
      number: 1,
      prompt: 'Which organ produces insulin?',
      options: ['Liver', 'Pancreas', 'Kidney', 'Spleen'],
      correctIndex: 1,
    );

    test('resolves the correct answer text', () {
      expect(question.correctAnswer, 'Pancreas');
    });

    test('labels options with printed letters', () {
      expect(question.letterFor(0), 'A');
      expect(question.letterFor(3), 'D');
    });

    test('rejects an out-of-range answer index', () {
      const broken = PastPaperQuestion(
        id: 'q2',
        paperId: 'p1',
        number: 2,
        prompt: 'A malformed question here',
        options: ['A', 'B'],
        correctIndex: 7,
      );
      expect(broken.isWellFormed, isFalse);
      expect(broken.correctAnswer, isEmpty);
    });
  });
}
