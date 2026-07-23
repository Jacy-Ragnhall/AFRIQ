import 'dart:convert';

import 'package:afriq/data/services/fake_ai_service.dart';
import 'package:afriq/data/services/gemini_ai_service.dart';
import 'package:afriq/domain/models/audio_overview.dart';
import 'package:afriq/domain/services/ai_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

AudioSegment segment(String text, {int position = 0, String? label}) {
  return AudioSegment(
    id: 's$position',
    overviewId: 'o1',
    position: position,
    text: text,
    label: label,
  );
}

void main() {
  group('AudioSegment duration', () {
    test('estimates from word count at 150 words per minute', () {
      final words = List.filled(150, 'word').join(' ');
      expect(segment(words).estimatedDuration.inSeconds, 60);
    });

    test('never estimates zero for a short segment', () {
      expect(segment('Hi.').estimatedDuration.inSeconds, greaterThan(0));
    });
  });

  group('AudioOverview', () {
    AudioOverview overview(List<AudioSegment> segments) {
      return AudioOverview(
        id: 'o1',
        notebookId: 'n1',
        title: 'Photosynthesis',
        segments: segments,
        createdAt: DateTime(2026, 7, 23),
        updatedAt: DateTime(2026, 7, 23),
      );
    }

    test('sums segment durations', () {
      final words = List.filled(150, 'word').join(' ');
      final o = overview([
        segment(words, position: 0),
        segment(words, position: 1),
      ]);
      expect(o.estimatedDuration.inSeconds, 120);
      expect(o.durationLabel, 'About 2 min');
    });

    test('labels a very short overview honestly', () {
      expect(overview([segment('Short.')]).durationLabel, 'Under a minute');
    });

    test('counts its segments', () {
      expect(overview([segment('a'), segment('b')]).segmentCount, 2);
      expect(overview(const []).segmentCount, 0);
    });
  });

  group('GeneratedSegment.isUsable', () {
    test('rejects fragments and over-long blocks', () {
      expect(
        const GeneratedSegment(text: 'This is a proper spoken sentence.')
            .isUsable,
        isTrue,
      );
      // Stray headings are usually a few characters.
      expect(const GeneratedSegment(text: 'Intro').isUsable, isFalse);
      // Speech engines cap utterance length, so huge blocks must be rejected.
      expect(
        GeneratedSegment(text: 'x' * 1500).isUsable,
        isFalse,
      );
    });
  });

  group('GeminiAiService script parsing', () {
    GeminiAiService serviceReturning(String body) {
      return GeminiAiService(
        apiKey: 'test-key',
        client: MockClient((_) async => http.Response(body, 200)),
      );
    }

    Future<List<GeneratedSegment>> generate(GeminiAiService s) {
      return s.generateAudioScript(
        sourceText: 'Photosynthesis converts light into chemical energy.',
        targetMinutes: 3,
      );
    }

    String envelope(Object payload) =>
        jsonEncode({'output_text': jsonEncode(payload)});

    test('parses labelled segments in order', () async {
      final body = envelope({
        'segments': [
          {
            'label': 'What this covers',
            'text': 'This overview explains how photosynthesis works.',
          },
          {
            'label': 'The main idea',
            'text': 'Plants convert light energy into chemical energy.',
          },
        ],
      });

      final segments = await generate(serviceReturning(body));
      expect(segments, hasLength(2));
      expect(segments.first.label, 'What this covers');
    });

    test('keeps a segment with no label', () async {
      final body = envelope({
        'segments': [
          {'text': 'Plants convert light energy into chemical energy.'},
        ],
      });

      final segments = await generate(serviceReturning(body));
      expect(segments.single.label, isNull);
    });

    test('drops fragments and over-long blocks', () async {
      final body = envelope({
        'segments': [
          {'text': 'Plants convert light energy into chemical energy.'},
          {'text': 'Hi'},
          {'text': 'x' * 2000},
          {'label': 'no text field at all'},
        ],
      });

      final segments = await generate(serviceReturning(body));
      expect(segments, hasLength(1));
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

  group('FakeAiService script generation', () {
    const service = FakeAiService();

    const passage = '''
Photosynthesis is the process by which green plants convert light energy into
chemical energy stored in glucose. The chloroplast is the organelle where this
reaction takes place inside plant cells. Chlorophyll absorbs light most strongly
in the blue and red regions of the spectrum. Respiration releases the energy
stored in glucose for use by the organism. Plants also exchange gases through
small openings called stomata on the underside of leaves.
''';

    test('produces an opening and a closing segment', () async {
      final segments = await service.generateAudioScript(
        sourceText: passage,
        targetMinutes: 3,
        subject: 'Biology',
      );

      expect(segments.length, greaterThanOrEqualTo(3));
      expect(segments.first.label, 'What this covers');
      expect(segments.first.text, contains('Biology'));
      expect(segments.last.label, 'Before you stop');
    });

    test('every segment is usable', () async {
      final segments = await service.generateAudioScript(
        sourceText: passage,
        targetMinutes: 5,
      );
      for (final s in segments) {
        expect(s.isUsable, isTrue, reason: s.text);
      }
    });

    // Extracted PDF text is full of artefacts a voice reads out literally.
    test('strips characters a speech engine would mispronounce', () async {
      const messy = '''
The mitochondrion [1] is the powerhouse of the cell. It produces ATP * through
oxidative phosphorylation & related processes. The inner membrane is folded into
structures called cristae which increase the available surface area greatly.
Energy release depends on the proton gradient across that inner membrane.
''';

      final segments = await service.generateAudioScript(
        sourceText: messy,
        targetMinutes: 3,
      );

      final spoken = segments.map((s) => s.text).join(' ');
      expect(spoken, isNot(contains('[1]')));
      expect(spoken, isNot(contains('*')));
      expect(spoken, isNot(contains('&')));
      expect(spoken, contains('and'));
    });

    test('is deterministic for the same input', () async {
      final a =
          await service.generateAudioScript(sourceText: passage, targetMinutes: 3);
      final b =
          await service.generateAudioScript(sourceText: passage, targetMinutes: 3);
      expect(a.map((s) => s.text).toList(), b.map((s) => s.text).toList());
    });

    test('throws a readable error on material that is too thin', () async {
      await expectLater(
        service.generateAudioScript(sourceText: 'Short.', targetMinutes: 3),
        throwsA(isA<AiException>()),
      );
    });
  });
}
