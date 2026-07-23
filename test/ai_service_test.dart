import 'dart:convert';

import 'package:afriq/data/services/fake_ai_service.dart';
import 'package:afriq/data/services/gemini_ai_service.dart';
import 'package:afriq/domain/services/ai_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// Builds a Gemini service whose HTTP layer returns [body] with [status].
GeminiAiService serviceReturning(String body, {int status = 200}) {
  return GeminiAiService(
    apiKey: 'test-key',
    client: MockClient((_) async => http.Response(body, status)),
  );
}

Future<List<GeneratedCard>> generate(GeminiAiService service) {
  return service.generateFlashcards(
    sourceText: 'Photosynthesis converts light energy into chemical energy.',
    count: 2,
  );
}

void main() {
  group('GeminiAiService response parsing', () {
    // The documented envelope.
    test('reads output_text at the top level', () async {
      final body = jsonEncode({
        'output_text': jsonEncode({
          'cards': [
            {'question': 'What does photosynthesis convert?', 'answer': 'Light energy into chemical energy.'},
          ],
        }),
      });

      final cards = await generate(serviceReturning(body));
      expect(cards, hasLength(1));
      expect(cards.single.question, 'What does photosynthesis convert?');
    });

    test('reads output_text nested under interaction', () async {
      final body = jsonEncode({
        'interaction': {
          'output_text': jsonEncode({
            'cards': [
              {'question': 'What does photosynthesis convert?', 'answer': 'Light into chemical energy.'},
            ],
          }),
        },
      });

      final cards = await generate(serviceReturning(body));
      expect(cards, hasLength(1));
    });

    // An account still on the previous API must keep working.
    test('reads the legacy candidates/content/parts envelope', () async {
      final body = jsonEncode({
        'candidates': [
          {
            'content': {
              'parts': [
                {
                  'text': jsonEncode({
                    'cards': [
                      {'question': 'What is the powerhouse of the cell?', 'answer': 'The mitochondrion.'},
                    ],
                  }),
                },
              ],
            },
          },
        ],
      });

      final cards = await generate(serviceReturning(body));
      expect(cards, hasLength(1));
      expect(cards.single.answer, 'The mitochondrion.');
    });

    test('accepts a bare array payload as well as a cards object', () async {
      final body = jsonEncode({
        'output_text': jsonEncode([
          {'question': 'What is the capital of Cameroon?', 'answer': 'YaoundÃ©'},
        ]),
      });

      final cards = await generate(serviceReturning(body));
      expect(cards, hasLength(1));
    });

    test('keeps an optional hint and drops an empty one', () async {
      final body = jsonEncode({
        'output_text': jsonEncode({
          'cards': [
            {'question': 'What is the capital of Cameroon?', 'answer': 'YaoundÃ©', 'hint': 'Starts with Y'},
            {'question': 'What is the largest city?', 'answer': 'Douala', 'hint': '   '},
          ],
        }),
      });

      final cards = await generate(serviceReturning(body));
      expect(cards[0].hint, 'Starts with Y');
      expect(cards[1].hint, isNull);
    });

    test('silently drops malformed and degenerate cards', () async {
      final body = jsonEncode({
        'output_text': jsonEncode({
          'cards': [
            {'question': 'What is the capital of Cameroon?', 'answer': 'YaoundÃ©'},
            {'question': 'Too short', 'answer': ''}, // empty answer
            {'question': 'Same', 'answer': 'Same'}, // question == answer
            {'answer': 'no question at all'},
            'not even an object',
          ],
        }),
      });

      final cards = await generate(serviceReturning(body));
      expect(cards, hasLength(1));
    });
  });

  group('GeminiAiService failure modes', () {
    test('a missing key is reported as a configuration error', () async {
      final service = GeminiAiService(
        apiKey: '',
        client: MockClient((_) async => http.Response('{}', 200)),
      );

      expect(service.isReal, isFalse);
      await expectLater(
        generate(service),
        throwsA(isA<AiException>().having((e) => e.isConfigError, 'isConfigError', isTrue)),
      );
    });

    test('a rejected key is reported as a configuration error', () async {
      await expectLater(
        generate(serviceReturning('{"error":"bad key"}', status: 401)),
        throwsA(isA<AiException>().having((e) => e.isConfigError, 'isConfigError', isTrue)),
      );
    });

    test('rate limiting is reported as transient, not a config problem',
        () async {
      await expectLater(
        generate(serviceReturning('{}', status: 429)),
        throwsA(isA<AiException>().having((e) => e.isConfigError, 'isConfigError', isFalse)),
      );
    });

    // The key property: an unrecognised envelope must fail loudly with the
    // raw body attached, never silently produce an empty deck.
    test('an unrecognised envelope throws with the raw body in the detail',
        () async {
      await expectLater(
        generate(serviceReturning('{"something":"unexpected"}')),
        throwsA(
          isA<AiException>().having(
            (e) => e.detail,
            'detail',
            allOf(contains('no output text'), contains('unexpected')),
          ),
        ),
      );
    });

    test('non-JSON model output throws rather than returning nothing',
        () async {
      final body = jsonEncode({'output_text': 'Sure! Here are your cards:'});
      await expectLater(
        generate(serviceReturning(body)),
        throwsA(isA<AiException>().having(
          (e) => e.detail,
          'detail',
          contains('not JSON'),
        )),
      );
    });

    test('a non-JSON HTTP body throws with the body attached', () async {
      await expectLater(
        generate(serviceReturning('<html>502 Bad Gateway</html>')),
        throwsA(isA<AiException>().having(
          (e) => e.detail,
          'detail',
          contains('502'),
        )),
      );
    });
  });

  group('FakeAiService', () {
    const service = FakeAiService();

    const passage = '''
Photosynthesis is the process by which green plants convert light energy into
chemical energy stored in glucose. The chloroplast is the organelle where this
reaction takes place in plant cells. Chlorophyll absorbs light most strongly in
the blue and red regions of the visible spectrum.
''';

    test('is honest about not being a real generator', () {
      expect(service.isReal, isFalse);
      expect(service.displayName, 'Offline generator');
    });

    test('produces usable cards from real prose', () async {
      final cards = await service.generateFlashcards(
        sourceText: passage,
        count: 5,
      );

      expect(cards, isNotEmpty);
      for (final card in cards) {
        expect(card.isUsable, isTrue, reason: 'card: ${card.question}');
      }
    });

    test('never returns more than the requested count', () async {
      final cards = await service.generateFlashcards(
        sourceText: passage,
        count: 2,
      );
      expect(cards.length, lessThanOrEqualTo(2));
    });

    test('is deterministic for the same input', () async {
      final first = await service.generateFlashcards(sourceText: passage, count: 5);
      final second = await service.generateFlashcards(sourceText: passage, count: 5);
      expect(
        first.map((c) => c.question).toList(),
        second.map((c) => c.question).toList(),
      );
    });

    test('throws a readable error when there is nothing to work with',
        () async {
      await expectLater(
        service.generateFlashcards(sourceText: 'Too short.', count: 5),
        throwsA(isA<AiException>()),
      );
    });
  });

  group('GeneratedCard.isUsable', () {
    test('rejects blank, stub and tautological cards', () {
      expect(const GeneratedCard(question: 'What is the capital?', answer: 'YaoundÃ©').isUsable, isTrue);
      expect(const GeneratedCard(question: 'Hi?', answer: 'YaoundÃ©').isUsable, isFalse);
      expect(const GeneratedCard(question: 'What is the capital?', answer: '  ').isUsable, isFalse);
      expect(const GeneratedCard(question: 'Same thing here', answer: 'Same thing here').isUsable, isFalse);
    });
  });
}
