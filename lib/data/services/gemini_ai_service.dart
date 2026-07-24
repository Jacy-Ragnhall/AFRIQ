import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../../core/config/afriq_config.dart';
import '../../domain/models/quiz_difficulty.dart';
import '../../domain/services/ai_service.dart';

/// Gemini-backed generator.
///
/// Talks to the Interactions API directly over REST rather than through an
/// SDK: one HTTP call is the whole integration, and it keeps the app's
/// dependency surface small.
///
/// The API key is read from build-time configuration and never persisted.
/// When AFRIQ eventually has a server this class is replaced by one that calls
/// it, so the key stops living on devices at all — see the note in the README.
class GeminiAiService implements AiService {
  GeminiAiService({
    http.Client? client,
    String? apiKey,
    String? model,
  })  : _client = client ?? http.Client(),
        _apiKey = apiKey ?? AfriqConfig.geminiApiKey,
        _model = model ?? AfriqConfig.geminiModel;

  final http.Client _client;
  final String _apiKey;
  final String _model;

  static final Uri _endpoint = Uri.parse(
    'https://generativelanguage.googleapis.com/v1beta/interactions',
  );

  @override
  bool get isReal => _apiKey.isNotEmpty;

  @override
  String get displayName => 'Gemini';

  @override
  Future<List<GeneratedCard>> generateFlashcards({
    required String sourceText,
    required int count,
    String? subject,
    String? examLabel,
    String languageCode = 'en',
  }) async {
    final body = await _request(
      prompt: _buildCardPrompt(
        sourceText: sourceText,
        count: count,
        subject: subject,
        examLabel: examLabel,
        languageCode: languageCode,
      ),
      schema: _cardsSchema,
    );
    return _parseCards(body);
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
    final body = await _request(
      prompt: _buildQuizPrompt(
        sourceText: sourceText,
        count: count,
        subject: subject,
        examLabel: examLabel,
        languageCode: languageCode,
        difficulty: difficulty,
      ),
      schema: _questionsSchema,
    );
    return _parseQuestions(body);
  }

  @override
  Future<List<GeneratedSegment>> generateAudioScript({
    required String sourceText,
    required int targetMinutes,
    String? subject,
    String? examLabel,
    String languageCode = 'en',
  }) async {
    final body = await _request(
      prompt: _buildScriptPrompt(
        sourceText: sourceText,
        targetMinutes: targetMinutes,
        subject: subject,
        examLabel: examLabel,
        languageCode: languageCode,
      ),
      schema: _scriptSchema,
    );
    return _parseSegments(body);
  }

  /// How many times a transient failure is retried before giving up.
  static const int _maxAttempts = 4;

  /// Performs the call and returns the raw response body, mapping transport
  /// and HTTP failures onto student-readable exceptions.
  ///
  /// Retries transient failures — an overloaded model (500/503) or a rate
  /// limit (429) — with exponential backoff. These are common and temporary:
  /// the live API returns 500 "experiencing high demand" under load, and
  /// failing a student's generation on the first blip would be needless.
  Future<String> _request({
    required String prompt,
    required Map<String, Object?> schema,
  }) async {
    if (_apiKey.isEmpty) {
      throw const AiException(
        'No AI key is configured on this build.',
        isConfigError: true,
      );
    }

    final body = jsonEncode({
      'model': _model,
      'input': prompt,
      'response_format': {
        'type': 'text',
        'mime_type': 'application/json',
        'schema': schema,
      },
      'stream': false,
    });

    AiException? lastError;
    for (var attempt = 1; attempt <= _maxAttempts; attempt++) {
      final http.Response response;
      try {
        response = await _client
            .post(
              _endpoint,
              headers: {
                'x-goog-api-key': _apiKey,
                'Content-Type': 'application/json',
              },
              body: body,
            )
            .timeout(const Duration(seconds: 90));
      } on SocketException {
        throw const AiException(
          'Could not reach the AI service. Check your internet connection.',
        );
      } catch (e) {
        throw AiException(
          'The AI service took too long to respond.',
          detail: '$e',
        );
      }

      final status = response.statusCode;
      if (status == 200) return response.body;

      // A rejected key or a genuinely bad request will not fix itself, so
      // these fail immediately rather than burning retries.
      if (status == 401 || status == 403) {
        throw AiException(
          'The AI key was rejected.',
          isConfigError: true,
          detail: 'HTTP $status: ${response.body}',
        );
      }
      if (status == 400) {
        throw AiException(
          'The AI service could not process this request.',
          detail: 'HTTP 400: ${_truncate(response.body)}',
        );
      }

      // 429 splits two ways. A per-minute rate limit clears in seconds, but a
      // daily free-tier quota does not — retrying that only makes the student
      // wait before the same failure. Tell them which it is and stop.
      if (status == 429) {
        final body = response.body.toLowerCase();
        final isDailyQuota = body.contains('quota') || body.contains('daily');
        throw AiException(
          isDailyQuota
              ? "You've reached today's free AI limit. It resets tomorrow — or "
                  'the app owner can raise it in the Google AI console.'
              : 'The AI service is busy. Wait a moment and try again.',
          detail: 'HTTP 429: ${_truncate(response.body)}',
        );
      }

      // 5xx is a transient overload — the live API returns 500 "experiencing
      // high demand" under load. Worth riding out with a short backoff.
      lastError = AiException(
        'The AI service is temporarily overloaded.',
        detail: 'HTTP $status: ${_truncate(response.body)}',
      );

      if (attempt < _maxAttempts) {
        // 0.8s, 1.6s, 3.2s. Enough to ride out a demand spike without making
        // the student wait too long before we surface a failure.
        final backoff = Duration(milliseconds: 800 * (1 << (attempt - 1)));
        await Future<void>.delayed(backoff);
      }
    }

    throw lastError ??
        const AiException('The AI service is unavailable right now.');
  }

  /// Pulls the model's JSON payload out of the envelope and returns the list
  /// of raw items, whether the model wrapped them under [key] or returned a
  /// bare array.
  List<Object?> _payloadItems(String responseBody, String key) {
    final Object? decoded;
    try {
      decoded = jsonDecode(responseBody);
    } on FormatException {
      throw AiException(
        'The AI service sent a response AFRIQ could not read.',
        detail: 'non-JSON body: ${_truncate(responseBody)}',
      );
    }

    final text = _extractOutputText(decoded);
    if (text == null) {
      throw AiException(
        'The AI service sent a response AFRIQ could not read.',
        detail: 'no output text in envelope: ${_truncate(responseBody)}',
      );
    }

    final Object? payload;
    try {
      payload = jsonDecode(text);
    } on FormatException {
      throw AiException(
        'The AI did not return usable results.',
        detail: 'model output was not JSON: ${_truncate(text)}',
      );
    }

    final items = switch (payload) {
      Map<Object?, Object?>() when payload[key] is List =>
        payload[key]! as List<Object?>,
      final List<Object?> list => list,
      _ => null,
    };

    if (items == null) {
      throw AiException(
        'The AI did not return usable results.',
        detail: 'unexpected payload shape: ${_truncate(text)}',
      );
    }

    return items;
  }

  /// Turns the payload into cards, dropping anything malformed.
  ///
  /// Parsing is deliberately permissive about envelope shape and deliberately
  /// loud when nothing is found: a silent null here would surface much later
  /// as an empty deck with no explanation.
  List<GeneratedCard> _parseCards(String responseBody) {
    return _payloadItems(responseBody, 'cards')
        .whereType<Map<Object?, Object?>>()
        .map((raw) {
          final question = raw['question'];
          final answer = raw['answer'];
          final hint = raw['hint'];
          if (question is! String || answer is! String) return null;
          return GeneratedCard(
            question: question.trim(),
            answer: answer.trim(),
            hint: hint is String && hint.trim().isNotEmpty
                ? hint.trim()
                : null,
          );
        })
        .nonNulls
        .where((card) => card.isUsable)
        .toList();
  }

  /// Turns the payload into quiz questions, dropping anything unanswerable.
  List<GeneratedQuestion> _parseQuestions(String responseBody) {
    return _payloadItems(responseBody, 'questions')
        .whereType<Map<Object?, Object?>>()
        .map((raw) {
          final prompt = raw['prompt'];
          final options = raw['options'];
          final correctIndex = raw['correctIndex'];
          final explanation = raw['explanation'];

          if (prompt is! String || options is! List) return null;
          // A model occasionally returns the index as a JSON string.
          final index = switch (correctIndex) {
            final int i => i,
            final String s => int.tryParse(s),
            _ => null,
          };
          if (index == null) return null;

          return GeneratedQuestion(
            prompt: prompt.trim(),
            options: options.whereType<String>().map((o) => o.trim()).toList(),
            correctIndex: index,
            explanation: explanation is String && explanation.trim().isNotEmpty
                ? explanation.trim()
                : null,
          );
        })
        .nonNulls
        .where((q) => q.isUsable)
        .toList();
  }

  /// Walks the response envelope looking for the generated text.
  ///
  /// The documented field is `output_text`, but it is accepted at the top
  /// level or nested under `interaction`, and the older `candidates` shape is
  /// still handled so an account pinned to the previous API keeps working.
  String? _extractOutputText(Object? decoded) {
    if (decoded is! Map<Object?, Object?>) return null;

    // The current Interactions API shape (verified live against the API):
    //   { steps: [ { type: "thought", ... },
    //              { type: "model_output",
    //                content: [ { type: "text", text: "..." } ] } ] }
    // The model's answer is in the model_output step; a preceding thought step
    // carries only an encrypted signature and no usable text.
    final steps = decoded['steps'];
    if (steps is List) {
      final buffer = StringBuffer();
      for (final step in steps) {
        if (step is! Map<Object?, Object?>) continue;
        if (step['type'] != 'model_output') continue;
        final content = step['content'];
        if (content is! List) continue;
        for (final item in content) {
          if (item is Map<Object?, Object?> && item['text'] is String) {
            buffer.write(item['text'] as String);
          }
        }
      }
      final text = buffer.toString();
      if (text.trim().isNotEmpty) return text;
    }

    final direct = decoded['output_text'];
    if (direct is String && direct.trim().isNotEmpty) return direct;

    final interaction = decoded['interaction'];
    if (interaction is Map<Object?, Object?>) {
      final nested = interaction['output_text'];
      if (nested is String && nested.trim().isNotEmpty) return nested;
    }

    // Legacy generateContent envelope:
    // { candidates: [ { content: { parts: [ { text: "..." } ] } } ] }
    final candidates = decoded['candidates'];
    if (candidates is List && candidates.isNotEmpty) {
      final first = candidates.first;
      if (first is Map<Object?, Object?>) {
        final content = first['content'];
        if (content is Map<Object?, Object?>) {
          final parts = content['parts'];
          if (parts is List && parts.isNotEmpty) {
            final part = parts.first;
            if (part is Map<Object?, Object?>) {
              final text = part['text'];
              if (text is String && text.trim().isNotEmpty) return text;
            }
          }
        }
      }
    }

    return null;
  }

  /// Turns the payload into script segments.
  List<GeneratedSegment> _parseSegments(String responseBody) {
    return _payloadItems(responseBody, 'segments')
        .whereType<Map<Object?, Object?>>()
        .map((raw) {
          final text = raw['text'];
          final label = raw['label'];
          if (text is! String) return null;
          return GeneratedSegment(
            text: text.trim(),
            label: label is String && label.trim().isNotEmpty
                ? label.trim()
                : null,
          );
        })
        .nonNulls
        .where((s) => s.isUsable)
        .toList();
  }

  String _buildScriptPrompt({
    required String sourceText,
    required int targetMinutes,
    String? subject,
    String? examLabel,
    required String languageCode,
  }) {
    final language = languageCode.startsWith('fr') ? 'French' : 'English';
    final exam = examLabel == null ? '' : ' preparing for $examLabel';
    final subjectLine = subject == null ? '' : ' The subject is $subject.';
    // 150 words per minute of clear narration.
    final targetWords = targetMinutes * 150;

    return '''
You are explaining study material aloud to a Cameroonian student$exam.$subjectLine

Write a spoken explainer of roughly $targetWords words, in $language, that will
be read out by a text-to-speech voice.

Rules:
- Write for the ear, not the eye. Short sentences. No bullet points, no
  markdown, no symbols, no numbered lists.
- Never write anything a voice cannot read naturally: no parentheses, no "e.g.",
  no "&", no equations in symbols. Spell out what a formula means in words.
- Open by saying what this material is about and why it matters for the exam.
- Then explain the main ideas in a sensible teaching order, not the order they
  happened to appear in the material.
- Call out the things students most often get wrong or confuse.
- Close with the two or three points most worth remembering.
- Explain only what the material actually contains. Never invent facts.
- Split the script into segments of 2 to 4 sentences each. Give every segment a
  short label of 2 to 4 words.

Study material:
"""
$sourceText
"""
''';
  }

  String _buildQuizPrompt({
    required String sourceText,
    required int count,
    String? subject,
    String? examLabel,
    required String languageCode,
    required QuizDifficulty difficulty,
  }) {
    final language = languageCode.startsWith('fr') ? 'French' : 'English';
    final exam = examLabel == null ? '' : ' preparing for $examLabel';
    final subjectLine = subject == null ? '' : ' The subject is $subject.';

    return '''
You are writing exam practice questions for a Cameroonian student$exam.$subjectLine

Write exactly $count multiple-choice questions from the study material below,
in $language.

Difficulty: ${difficulty.label}. ${difficulty.promptGuidance}

Rules:
- Test what the material actually says. Never invent facts that are not in it.
- Give exactly 4 options unless the question is genuinely true/false, in which
  case give exactly 2.
- Exactly one option must be correct. correctIndex is its 0-based position.
- Wrong options must be plausible to someone who half-learned the topic. Do not
  pad with obviously silly answers.
- All options should be about the same length. Do not make the correct one
  longest — that gives the answer away.
- Vary which position holds the correct answer.
- Write a one-sentence explanation of why the correct answer is right.
- Do not number the questions or refer to "the text" or "the passage".
- If the material is too thin for $count good questions, write fewer.

Study material:
"""
$sourceText
"""
''';
  }

  String _buildCardPrompt({
    required String sourceText,
    required int count,
    String? subject,
    String? examLabel,
    required String languageCode,
  }) {
    final language = languageCode.startsWith('fr') ? 'French' : 'English';
    final exam = examLabel == null ? '' : ' preparing for $examLabel';
    final subjectLine = subject == null ? '' : ' The subject is $subject.';

    return '''
You are helping a Cameroonian student$exam.$subjectLine

Write exactly $count flashcards from the study material below. Write them in $language.

Each card is a KEY QUESTION and its answer — the kind a student must be able to
answer to know the topic. Never a fill-in-the-blank or "complete this sentence".

Rules:
- Every question must be a real question ("What...", "Why...", "How...",
  "Define...", "State..."). Never blank out a word for the student to guess.
- Ask about the important ideas — definitions, causes, differences, processes,
  key facts an examiner tests — not incidental details.
- Ask about what the material actually says. Never invent facts not in it.
- One idea per card. If the answer needs "and" to join two ideas, split it.
- Questions must be answerable without seeing the material in front of you.
- Keep answers short: a sentence or two, or a worked value.
- Do not number the cards or refer to "the text" or "the passage".
- If the material is too thin to make $count good cards, make fewer.

Study material:
"""
$sourceText
"""
''';
  }

  static const Map<String, Object?> _cardsSchema = {
    'type': 'object',
    'properties': {
      'cards': {
        'type': 'array',
        'items': {
          'type': 'object',
          'properties': {
            'question': {
              'type': 'string',
              'description': 'The question shown on the front of the card.',
            },
            'answer': {
              'type': 'string',
              'description': 'The answer, kept to a sentence or two.',
            },
            'hint': {
              'type': 'string',
              'description': 'Optional short nudge, omitted if unhelpful.',
            },
          },
          'required': ['question', 'answer'],
        },
      },
    },
    'required': ['cards'],
  };

  static const Map<String, Object?> _questionsSchema = {
    'type': 'object',
    'properties': {
      'questions': {
        'type': 'array',
        'items': {
          'type': 'object',
          'properties': {
            'prompt': {
              'type': 'string',
              'description': 'The question itself.',
            },
            'options': {
              'type': 'array',
              'items': {'type': 'string'},
              'description': 'Answer choices: 4 normally, 2 for true/false.',
            },
            'correctIndex': {
              'type': 'integer',
              'description': '0-based index of the correct option.',
            },
            'explanation': {
              'type': 'string',
              'description': 'One sentence on why that answer is correct.',
            },
          },
          'required': ['prompt', 'options', 'correctIndex'],
        },
      },
    },
    'required': ['questions'],
  };

  static const Map<String, Object?> _scriptSchema = {
    'type': 'object',
    'properties': {
      'segments': {
        'type': 'array',
        'items': {
          'type': 'object',
          'properties': {
            'label': {
              'type': 'string',
              'description': 'Short section name, 2 to 4 words.',
            },
            'text': {
              'type': 'string',
              'description': 'Two to four sentences of spoken narration.',
            },
          },
          'required': ['text'],
        },
      },
    },
    'required': ['segments'],
  };

  static String _truncate(String value) =>
      value.length <= 400 ? value : '${value.substring(0, 400)}…';

  void dispose() => _client.close();
}
