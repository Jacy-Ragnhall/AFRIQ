import 'dart:convert';

import 'package:afriq/data/services/fake_ai_service.dart';
import 'package:afriq/data/services/gemini_ai_service.dart';
import 'package:afriq/domain/models/quiz.dart';
import 'package:afriq/domain/models/quiz_question.dart';
import 'package:afriq/domain/services/ai_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

QuizQuestion question({
  String id = 'q1',
  List<String> options = const ['YaoundÃ©', 'Douala', 'Bamenda', 'Garoua'],
  int correctIndex = 0,
  QuestionType type = QuestionType.multipleChoice,
  String? correctText,
  int timesAsked = 0,
  int timesCorrect = 0,
}) {
  return QuizQuestion(
    id: id,
    quizId: 'quiz1',
    notebookId: 'n1',
    prompt: 'What is the capital of Cameroon?',
    type: type,
    options: options,
    correctIndex: correctIndex,
    correctText: correctText,
    position: 0,
    timesAsked: timesAsked,
    timesCorrect: timesCorrect,
    createdAt: DateTime(2026, 7, 23),
  );
}

void main() {
  group('QuizQuestion validity', () {
    test('a well-formed multiple choice question is accepted', () {
      expect(question().isWellFormed, isTrue);
    });

    test('rejects fewer than two options', () {
      expect(question(options: ['Only one']).isWellFormed, isFalse);
    });

    test('rejects a blank option', () {
      expect(
        question(options: ['YaoundÃ©', '   ', 'Douala']).isWellFormed,
        isFalse,
      );
    });

    // A model sometimes returns an index past the end of the list, which
    // would leave a question with no correct answer at all.
    test('rejects an out-of-range correct index', () {
      expect(question(correctIndex: 9).isWellFormed, isFalse);
      expect(question(correctIndex: -1).isWellFormed, isFalse);
    });

    test('rejects duplicate options, which make two answers defensible', () {
      expect(
        question(options: ['YaoundÃ©', 'Douala', 'yaoundÃ© ', 'Garoua'])
            .isWellFormed,
        isFalse,
      );
    });

    test('a short-answer question needs expected text, not options', () {
      expect(
        question(
          type: QuestionType.shortAnswer,
          options: const [],
          correctIndex: -1,
          correctText: 'YaoundÃ©',
        ).isWellFormed,
        isTrue,
      );
      expect(
        question(
          type: QuestionType.shortAnswer,
          options: const [],
          correctIndex: -1,
        ).isWellFormed,
        isFalse,
      );
    });
  });

  group('QuizQuestion grading', () {
    test('marks the correct choice and only that choice', () {
      final q = question(correctIndex: 2);
      expect(q.isCorrectChoice(2), isTrue);
      expect(q.isCorrectChoice(0), isFalse);
      expect(q.correctAnswer, 'Bamenda');
    });

    test('short answer is never auto-graded', () {
      final q = question(
        type: QuestionType.shortAnswer,
        options: const [],
        correctIndex: -1,
        correctText: 'YaoundÃ©',
      );
      expect(q.type.isAutoGraded, isFalse);
      expect(q.isCorrectChoice(0), isFalse);
      expect(q.correctAnswer, 'YaoundÃ©');
    });
  });

  group('weak spot detection', () {
    test('needs history before judging a question', () {
      expect(question(timesAsked: 1, timesCorrect: 0).isWeakSpot, isFalse);
    });

    test('flags a question missed more often than not', () {
      expect(question(timesAsked: 4, timesCorrect: 1).isWeakSpot, isTrue);
      expect(question(timesAsked: 4, timesCorrect: 3).isWeakSpot, isFalse);
    });
  });

  group('QuizAttempt scoring', () {
    QuizAttempt attempt(int correct, int total) => QuizAttempt(
          id: 'a1',
          quizId: 'quiz1',
          correctCount: correct,
          totalCount: total,
          startedAt: DateTime(2026, 7, 23),
          completedAt: DateTime(2026, 7, 23, 0, 10),
        );

    test('computes a whole-percent score', () {
      expect(attempt(7, 10).scorePercent, 70);
      expect(attempt(1, 3).scorePercent, 33);
      expect(attempt(0, 10).scorePercent, 0);
    });

    test('an empty attempt scores zero rather than dividing by zero', () {
      expect(attempt(0, 0).scorePercent, 0);
    });

    test('50% is the pass line', () {
      expect(attempt(5, 10).isPass, isTrue);
      expect(attempt(4, 10).isPass, isFalse);
    });
  });

  group('GeminiAiService quiz parsing', () {
    GeminiAiService serviceReturning(String body, {int status = 200}) {
      return GeminiAiService(
        apiKey: 'test-key',
        client: MockClient((_) async => http.Response(body, status)),
      );
    }

    Future<List<GeneratedQuestion>> generate(GeminiAiService s) {
      return s.generateQuiz(
        sourceText: 'YaoundÃ© is the capital of Cameroon.',
        count: 2,
      );
    }

    String envelope(Object payload) =>
        jsonEncode({'output_text': jsonEncode(payload)});

    test('parses well-formed questions', () async {
      final body = envelope({
        'questions': [
          {
            'prompt': 'What is the capital of Cameroon?',
            'options': ['YaoundÃ©', 'Douala', 'Bamenda', 'Garoua'],
            'correctIndex': 0,
            'explanation': 'YaoundÃ© is the political capital.',
          },
        ],
      });

      final questions = await generate(serviceReturning(body));
      expect(questions, hasLength(1));
      expect(questions.single.correctIndex, 0);
      expect(questions.single.explanation, 'YaoundÃ© is the political capital.');
    });

    // Models sometimes emit the index as a string despite the schema.
    test('accepts a correctIndex sent as a string', () async {
      final body = envelope({
        'questions': [
          {
            'prompt': 'What is the capital of Cameroon?',
            'options': ['YaoundÃ©', 'Douala'],
            'correctIndex': '1',
          },
        ],
      });

      final questions = await generate(serviceReturning(body));
      expect(questions.single.correctIndex, 1);
    });

    test('drops unanswerable questions rather than showing them', () async {
      final body = envelope({
        'questions': [
          {
            'prompt': 'What is the capital of Cameroon?',
            'options': ['YaoundÃ©', 'Douala', 'Bamenda', 'Garoua'],
            'correctIndex': 0,
          },
          {
            'prompt': 'Out of range',
            'options': ['A', 'B'],
            'correctIndex': 7,
          },
          {
            'prompt': 'Only one option',
            'options': ['A'],
            'correctIndex': 0,
          },
          {
            'prompt': 'Duplicate options here',
            'options': ['A', 'a'],
            'correctIndex': 0,
          },
          {'prompt': 'no options at all', 'correctIndex': 0},
        ],
      });

      final questions = await generate(serviceReturning(body));
      expect(questions, hasLength(1));
      expect(questions.single.prompt, 'What is the capital of Cameroon?');
    });

    test('an unrecognised envelope throws with the raw body attached',
        () async {
      await expectLater(
        generate(serviceReturning('{"nope":1}')),
        throwsA(isA<AiException>().having(
          (e) => e.detail,
          'detail',
          contains('no output text'),
        )),
      );
    });
  });

  group('FakeAiService quiz generation', () {
    const service = FakeAiService();

    const passage = '''
Photosynthesis is the process by which green plants convert light energy into
chemical energy stored in glucose. The chloroplast is the organelle where this
reaction takes place inside plant cells. Chlorophyll absorbs light most strongly
in the blue and red regions of the spectrum. Respiration releases the energy
stored in glucose for use by the organism.
''';

    test('produces answerable questions with real distractors', () async {
      final questions =
          await service.generateQuiz(sourceText: passage, count: 4);

      expect(questions, isNotEmpty);
      for (final q in questions) {
        expect(q.isUsable, isTrue, reason: q.prompt);
        expect(q.options, hasLength(4));
        // The correct option must genuinely be among the choices.
        expect(q.correctIndex, inInclusiveRange(0, q.options.length - 1));
      }
    });

    test('never returns more than the requested count', () async {
      final questions =
          await service.generateQuiz(sourceText: passage, count: 2);
      expect(questions.length, lessThanOrEqualTo(2));
    });

    test('is deterministic for the same input', () async {
      final a = await service.generateQuiz(sourceText: passage, count: 3);
      final b = await service.generateQuiz(sourceText: passage, count: 3);
      expect(a.map((q) => q.prompt).toList(), b.map((q) => q.prompt).toList());
    });

    test('throws a readable error on material that is too thin', () async {
      await expectLater(
        service.generateQuiz(sourceText: 'Short.', count: 5),
        throwsA(isA<AiException>()),
      );
    });
  });

  group('GeneratedQuestion.isUsable', () {
    test('rejects the shapes that would break the quiz screen', () {
      const good = GeneratedQuestion(
        prompt: 'What is the capital?',
        options: ['YaoundÃ©', 'Douala'],
        correctIndex: 0,
      );
      expect(good.isUsable, isTrue);

      expect(
        const GeneratedQuestion(prompt: 'Hi', options: ['a', 'b'], correctIndex: 0).isUsable,
        isFalse,
      );
      expect(
        const GeneratedQuestion(prompt: 'What is the capital?', options: ['a'], correctIndex: 0).isUsable,
        isFalse,
      );
      expect(
        const GeneratedQuestion(prompt: 'What is the capital?', options: ['a', 'b'], correctIndex: 5).isUsable,
        isFalse,
      );
    });
  });
}
