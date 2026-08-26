import 'dart:math';

import '../../domain/models/quiz_difficulty.dart';
import '../../domain/services/ai_service.dart';

/// Offline generator used when no AI key is configured.
///
/// It does real work — it pulls the most substantial sentences out of the
/// source and turns them into cloze-style and definition questions — so the
/// whole study flow can be built, demoed and tested with no network and no
/// cost. It is not a language model and does not pretend to be: the UI labels
/// decks it produces as offline so a student is never misled about quality.
class FakeAiService implements AiService {
  const FakeAiService();

  @override
  bool get isReal => false;

  @override
  String get displayName => 'Offline generator';

  @override
  Future<List<GeneratedCard>> generateFlashcards({
    required String sourceText,
    required int count,
    String? subject,
    String? examLabel,
    String languageCode = 'en',
  }) async {
    // A visible pause: instant results would make the loading UI untestable,
    // and every real generator will take time.
    await Future<void>.delayed(const Duration(milliseconds: 900));

    final sentences = _sentences(sourceText);
    if (sentences.isEmpty) {
      throw const AiException(
        'There is not enough text here to make flashcards from.',
      );
    }

    final cards = <GeneratedCard>[];

    for (final sentence in sentences) {
      if (cards.length >= count) break;

      // Prefer a definition ("What is X?"). Otherwise ask a recall question
      // about the sentence's key idea. Never a fill-in-the-blank — those test
      // sentence memory, not understanding.
      final card = _asDefinition(sentence) ?? _asRecallQuestion(sentence);
      if (card != null) cards.add(card);
    }

    if (cards.isEmpty) {
      throw const AiException(
        'This material could not be turned into flashcards offline. '
        'Connect an AI key for better results.',
      );
    }

    return cards;
  }

  @override
  Future<List<GeneratedQuestion>> generateQuiz({
    required String sourceText,
    required int count,
    String? subject,
    String? examLabel,
    String languageCode = 'en',
    QuizDifficulty difficulty = QuizDifficulty.medium,
  }) async {
    // The offline generator cannot really vary difficulty — it works by
    // blanking terms, not by reasoning — so it accepts the parameter for
    // interface parity and ignores it. The UI already labels offline output
    // as basic, so this does not mislead anyone.
    await Future<void>.delayed(const Duration(milliseconds: 900));

    final sentences = _sentences(sourceText);
    if (sentences.length < 2) {
      throw const AiException(
        'There is not enough text here to make a quiz from.',
      );
    }

    final random = Random(sourceText.length + 7);

    // Distractors are drawn from terms that actually appear elsewhere in the
    // material. Random words would be obviously wrong and teach nothing;
    // real terms from the same topic at least force a decision.
    final vocabulary = _significantTerms(sourceText);
    if (vocabulary.length < 4) {
      throw const AiException(
        'This material is too short to build a quiz from offline. '
        'Connect an AI key for better results.',
      );
    }

    final questions = <GeneratedQuestion>[];

    for (final sentence in sentences) {
      if (questions.length >= count) break;

      final target = _keyTerm(sentence);
      if (target == null) continue;

      final distractors = vocabulary
          .where((t) => t.toLowerCase() != target.toLowerCase())
          .toList()
        ..shuffle(random);
      if (distractors.length < 3) continue;

      final options = <String>[target, ...distractors.take(3)]..shuffle(random);
      final correctIndex = options.indexOf(target);

      questions.add(
        GeneratedQuestion(
          prompt: 'Complete: '
              '${sentence.replaceAll(RegExp(RegExp.escape(target)), '_____')}',
          options: options,
          correctIndex: correctIndex,
          explanation: 'The material states: "$sentence"',
        ),
      );
    }

    if (questions.isEmpty) {
      throw const AiException(
        'This material could not be turned into a quiz offline. '
        'Connect an AI key for better results.',
      );
    }

    return questions;
  }

  @override
  Future<List<GeneratedSegment>> generateAudioScript({
    required String sourceText,
    required int targetMinutes,
    String? subject,
    String? examLabel,
    String languageCode = 'en',
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 900));

    final sentences = _sentences(sourceText);
    if (sentences.length < 3) {
      throw const AiException(
        'There is not enough text here to build an audio overview from.',
      );
    }

    final topic = subject ?? 'this material';
    // 150 words a minute, and segments run 2-4 sentences.
    final targetSentences = (targetMinutes * 150 / 20).round().clamp(6, 40);
    final selected = sentences.take(targetSentences).toList();

    final segments = <GeneratedSegment>[
      GeneratedSegment(
        label: 'What this covers',
        text: 'This is your audio overview of $topic. '
            'It reads through the main points from the sources you added, '
            'so you can revise while your hands are busy.',
      ),
    ];

    // Group into 3-sentence chunks so playback has sensible skip points.
    for (var i = 0; i < selected.length; i += 3) {
      final chunk = selected.skip(i).take(3).toList();
      if (chunk.isEmpty) break;
      segments.add(
        GeneratedSegment(
          label: 'Point ${(i ~/ 3) + 1}',
          text: _speakable(chunk.join(' ')),
        ),
      );
    }

    segments.add(
      const GeneratedSegment(
        label: 'Before you stop',
        text: 'That is the end of this overview. '
            'Go back over any part that did not stick, and try the flashcards '
            'or a quiz on the same notebook to check what you actually '
            'remember.',
      ),
    );

    return segments.where((s) => s.isUsable).toList();
  }

  @override
  Future<String> answerFromSources({
    required String sourceText,
    required String question,
    List<TutorExchange> history = const [],
    String? subject,
    String? examLabel,
    String languageCode = 'en',
  }) async {
    // The offline generator cannot reason over a question. The tutor is only
    // offered when a real model is configured, so this is a guard, not a path
    // a student normally reaches.
    throw const AiException(
      'The tutor needs an AI key, which this build does not have. Ask the app '
      'owner to add one to unlock it.',
      isConfigError: true,
    );
  }

  @override
  Future<String> answerSupport({
    required String appInfo,
    required String question,
    List<TutorExchange> history = const [],
    String languageCode = 'en',
  }) async {
    // No model, so the support bot is off; the Help screen falls back to the
    // FAQ and the "Message support" / "Get a tutor" options instead.
    throw const AiException(
      'The support bot needs an AI key, which this build does not have.',
      isConfigError: true,
    );
  }

  /// Removes things a text-to-speech voice reads badly.
  ///
  /// Extracted PDF text is full of artefacts — bracketed citations, bullet
  /// glyphs, stray symbols — that a voice will either mispronounce or read out
  /// literally as "asterisk".
  String _speakable(String text) {
    return text
        .replaceAll(RegExp(r'\[[^\]]*\]'), '')
        .replaceAll(RegExp(r'[*_#•·>|]'), ' ')
        .replaceAll('&', ' and ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  /// Distinct, reasonably long, non-stopword terms across the whole text.
  List<String> _significantTerms(String text) {
    final seen = <String, String>{};
    for (final raw in text.split(RegExp(r'[^A-Za-zÀ-ÿ-]+'))) {
      if (raw.length < 6) continue;
      final key = raw.toLowerCase();
      if (_stopWords.contains(key)) continue;
      seen.putIfAbsent(key, () => raw);
    }
    return seen.values.toList();
  }

  /// The most distinctive single term in a sentence, used as the answer.
  String? _keyTerm(String sentence) {
    String? best;
    for (final word in sentence.split(' ')) {
      final clean = word.replaceAll(RegExp(r'[^A-Za-zÀ-ÿ-]'), '');
      if (clean.length < 6) continue;
      if (_stopWords.contains(clean.toLowerCase())) continue;
      if (best == null || clean.length > best.length) best = clean;
    }
    return best;
  }

  static const Set<String> _stopWords = {
    'the', 'and', 'that', 'this', 'with', 'from', 'which', 'have',
    'been', 'were', 'their', 'there', 'these', 'those', 'about',
    'would', 'could', 'should', 'because', 'between', 'other',
    'through', 'during', 'before', 'after', 'while', 'where',
    'process', 'called', 'known', 'using', 'within',
  };

  /// Splits into sentences that are substantial enough to question.
  List<String> _sentences(String text) {
    return text
        .split(RegExp(r'(?<=[.!?])\s+|\n+'))
        .map((s) => s.replaceAll(RegExp(r'\s+'), ' ').trim())
        .where((s) => s.length >= 40 && s.length <= 300)
        // Headings and list markers make poor questions.
        .where((s) => !s.startsWith('#') && !RegExp(r'^\d+[.)]\s').hasMatch(s))
        .where((s) => s.contains(' '))
        .toList();
  }

  /// Turns "X is Y" into "What is X?" / "Y".
  GeneratedCard? _asDefinition(String sentence) {
    final match = RegExp(
      r'^(.{3,60}?)\s+(?:is|are|was|were|means|refers to)\s+(.{15,})$',
      caseSensitive: false,
    ).firstMatch(sentence);
    if (match == null) return null;

    final subject = match.group(1)!.trim();
    final rest = match.group(2)!.trim().replaceAll(RegExp(r'[.]+$'), '');

    // A subject that is a whole clause makes a nonsense question.
    if (subject.split(' ').length > 6) return null;

    return GeneratedCard(
      question: 'What ${sentence.contains(RegExp(r'\bare\b')) ? 'are' : 'is'} '
          '$subject?',
      answer: rest,
    );
  }

  /// Turns a sentence into a recall question about its key idea, rather than a
  /// fill-in-the-blank. The answer is the fact itself, so the student recalls
  /// understanding rather than a single missing word.
  GeneratedCard? _asRecallQuestion(String sentence) {
    final term = _keyTerm(sentence);
    if (term == null) return null;

    final answer = sentence.replaceAll(RegExp(r'[.]+$'), '').trim();
    // Skip if the "answer" is trivially the question (degenerate one-idea line).
    if (answer.length < 24) return null;

    return GeneratedCard(
      question: 'What does the material say about $term?',
      answer: answer,
    );
  }
}
