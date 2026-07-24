import 'package:afriq/core/config/afriq_config.dart';
import 'package:afriq/data/services/gemini_ai_service.dart';
import 'package:afriq/domain/services/ai_service.dart';
import 'package:flutter_test/flutter_test.dart';

/// Hits the REAL Gemini API with a real key.
///
/// Not part of the normal suite: it needs a key and a network. Run explicitly:
///   flutter test --dart-define-from-file=dart_define.json test/live/gemini_live_test.dart
///
/// Its job is to tell us whether GeminiAiService matches the current API, so
/// the prints matter more than the assertions.
void main() {
  final hasKey = AfriqConfig.geminiApiKey.isNotEmpty;

  const passage = '''
Photosynthesis is the process by which green plants convert light energy into
chemical energy stored in glucose. It takes place in the chloroplast, the
organelle that contains chlorophyll. Chlorophyll absorbs light most strongly in
the blue and red parts of the spectrum. The overall reaction takes in carbon
dioxide and water and releases oxygen as a by-product. Respiration is the
reverse process: it releases the energy stored in glucose for the cell to use.
''';

  test('flashcard generation against the live API', () async {
    final service = GeminiAiService();
    try {
      final cards = await service.generateFlashcards(
        sourceText: passage,
        count: 3,
        subject: 'Biology',
        examLabel: 'GCE Ordinary Level',
      );
      // ignore: avoid_print
      print('=== FLASHCARDS: ${cards.length} returned ===');
      for (final c in cards) {
        // ignore: avoid_print
        print('Q: ${c.question}\nA: ${c.answer}\n');
      }
      expect(cards, isNotEmpty);
    } on AiException catch (e) {
      // ignore: avoid_print
      print('=== AI EXCEPTION ===\nmessage: ${e.message}\ndetail: ${e.detail}');
      rethrow;
    } finally {
      service.dispose();
    }
    // gemini-3.6-flash is a thinking model — a single generation runs 30-40s,
    // plus retry backoff, well past the default 30s per-test limit.
  }, skip: hasKey ? false : 'no GEMINI_API_KEY in the build',
      timeout: const Timeout(Duration(minutes: 4)));

  test('quiz generation against the live API', () async {
    final service = GeminiAiService();
    try {
      final questions = await service.generateQuiz(
        sourceText: passage,
        count: 3,
        subject: 'Biology',
      );
      // ignore: avoid_print
      print('=== QUIZ: ${questions.length} returned ===');
      for (final q in questions) {
        // ignore: avoid_print
        print('${q.prompt}\n  options: ${q.options}\n  correct: ${q.correctIndex}\n');
      }
      expect(questions, isNotEmpty);
    } on AiException catch (e) {
      // ignore: avoid_print
      print('=== AI EXCEPTION ===\nmessage: ${e.message}\ndetail: ${e.detail}');
      rethrow;
    } finally {
      service.dispose();
    }
  }, skip: hasKey ? false : 'no GEMINI_API_KEY in the build',
      timeout: const Timeout(Duration(minutes: 4)));
}
