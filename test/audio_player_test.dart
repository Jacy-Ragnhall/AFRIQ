import 'dart:async';

import 'package:afriq/app/providers.dart';
import 'package:afriq/data/services/tts_service.dart';
import 'package:afriq/domain/models/audio_overview.dart';
import 'package:afriq/domain/repositories/audio_repository.dart';
import 'package:afriq/features/audio/audio_player_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Records what the player asked the engine to do, and lets a test hold an
/// utterance open to simulate speech that is still in progress.
class FakeTts implements TtsService {
  final List<String> spoken = [];
  int stopCalls = 0;
  TtsVoice? currentVoice;
  double speed = 1;

  /// Completed by the test to end the current utterance.
  Completer<void>? _utterance;

  bool initializeResult = true;
  List<TtsVoice> voices = const [
    TtsVoice(name: 'en-us-x-a', locale: 'en-US', label: 'Voice 1'),
    TtsVoice(name: 'en-us-x-b', locale: 'en-US', label: 'Voice 2'),
  ];

  @override
  Future<bool> initialize({String languageCode = 'en'}) async =>
      initializeResult;

  @override
  Future<void> speak(String text) {
    spoken.add(text);
    _utterance = Completer<void>();
    return _utterance!.future;
  }

  /// Ends the in-flight utterance, as the engine would when it finishes.
  void finishUtterance() {
    final c = _utterance;
    if (c != null && !c.isCompleted) c.complete();
  }

  @override
  Future<void> stop() async {
    stopCalls++;
    finishUtterance();
  }

  @override
  Future<void> pause() async => stop();

  @override
  Future<void> setSpeed(double multiplier) async => speed = multiplier;

  @override
  Future<List<TtsVoice>> americanVoices() async => voices;

  @override
  Future<void> setVoice(TtsVoice voice) async => currentVoice = voice;

  @override
  void dispose() {}
}

class FakeAudioRepository implements AudioRepository {
  FakeAudioRepository(this.overview);

  final AudioOverview? overview;

  @override
  Future<AudioOverview?> findWithSegments(String overviewId) async => overview;

  @override
  Stream<List<AudioOverview>> watchOverviews(String notebookId) =>
      const Stream.empty();

  @override
  Future<void> createWithSegments(AudioOverview overview) async {}

  @override
  Future<void> deleteOverview(String overviewId) async {}
}

AudioOverview buildOverview({int segmentCount = 3}) {
  final now = DateTime(2026, 7, 23);
  return AudioOverview(
    id: 'o1',
    notebookId: 'n1',
    title: 'Photosynthesis overview',
    createdAt: now,
    updatedAt: now,
    segments: [
      for (var i = 0; i < segmentCount; i++)
        AudioSegment(
          id: 's$i',
          overviewId: 'o1',
          position: i,
          text: 'This is segment number $i of the overview script.',
          label: 'Part $i',
        ),
    ],
  );
}

ProviderContainer makeContainer(FakeTts tts, AudioOverview? overview) {
  // ProviderContainer.test() disposes itself at the end of the test.
  return ProviderContainer.test(
    overrides: [
      ttsServiceProvider.overrideWithValue(tts),
      audioRepositoryProvider.overrideWithValue(FakeAudioRepository(overview)),
    ],
  );
}

/// Lets pending microtasks run. The controller loads asynchronously, so state
/// is only settled after the event loop turns.
Future<void> settle() async {
  for (var i = 0; i < 6; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  group('playback', () {
    test('speaks segments in order, advancing as each finishes', () async {
      final tts = FakeTts();
      final container = makeContainer(tts, buildOverview());
      final provider = audioPlayerProvider('o1');

      // Keep the provider alive for the duration of the test.
      container.listen(provider, (previous, next) {});
      await settle();

      final controller = container.read(provider.notifier);
      unawaited(controller.play());
      await settle();

      expect(tts.spoken, hasLength(1));
      expect(container.read(provider).index, 0);

      tts.finishUtterance();
      await settle();
      expect(container.read(provider).index, 1);
      expect(tts.spoken, hasLength(2));
    });

    test('stops at the last segment instead of looping', () async {
      final tts = FakeTts();
      final container = makeContainer(tts, buildOverview(segmentCount: 2));
      final provider = audioPlayerProvider('o1');
      container.listen(provider, (previous, next) {});
      await settle();

      final controller = container.read(provider.notifier);
      unawaited(controller.play());
      await settle();

      tts.finishUtterance();
      await settle();
      tts.finishUtterance();
      await settle();

      expect(container.read(provider).playing, isFalse);
      expect(tts.spoken, hasLength(2));
    });

    test('pause stops the engine and halts advancement', () async {
      final tts = FakeTts();
      final container = makeContainer(tts, buildOverview());
      final provider = audioPlayerProvider('o1');
      container.listen(provider, (previous, next) {});
      await settle();

      final controller = container.read(provider.notifier);
      unawaited(controller.play());
      await settle();

      await controller.pause();
      await settle();

      expect(tts.stopCalls, greaterThan(0));
      expect(container.read(provider).playing, isFalse);

      final spokenAfterPause = tts.spoken.length;
      await settle();
      expect(tts.spoken, hasLength(spokenAfterPause));
    });
  });

  // The bug this guards: the player kept reading the whole script aloud after
  // the screen was closed, because the provider was never disposed.
  group('disposal silences the engine', () {
    test('disposing mid-playback stops speech and speaks nothing more',
        () async {
      final tts = FakeTts();
      final container = makeContainer(tts, buildOverview(segmentCount: 5));
      final provider = audioPlayerProvider('o1');
      final sub = container.listen(provider, (previous, next) {});
      await settle();

      unawaited(container.read(provider.notifier).play());
      await settle();
      expect(tts.spoken, hasLength(1));

      // Closing the last listener disposes an auto-dispose provider, which is
      // what leaving the screen does.
      sub.close();
      await settle();

      expect(tts.stopCalls, greaterThan(0));

      final spokenAtDispose = tts.spoken.length;
      // Let any in-flight loop iteration run to completion.
      tts.finishUtterance();
      await settle();
      await settle();

      expect(
        tts.spoken,
        hasLength(spokenAtDispose),
        reason: 'no further segments may be spoken after disposal',
      );
    });

    test('the player provider is auto-dispose', () async {
      final tts = FakeTts();
      final container = makeContainer(tts, buildOverview());
      final provider = audioPlayerProvider('o1');

      final sub = container.listen(provider, (previous, next) {});
      await settle();
      sub.close();
      await settle();

      // A kept-alive provider would never have called stop().
      expect(
        tts.stopCalls,
        greaterThan(0),
        reason: 'provider must dispose when the last listener goes away',
      );
    });
  });

  group('voices', () {
    test('offers the device voices and selects one by default', () async {
      final tts = FakeTts();
      final container = makeContainer(tts, buildOverview());
      final provider = audioPlayerProvider('o1');
      container.listen(provider, (previous, next) {});
      await settle();

      final state = container.read(provider);
      expect(state.voices, hasLength(2));
      expect(state.voice, isNotNull);
      expect(tts.currentVoice, isNotNull);
    });

    test('changing voice stops playback before switching', () async {
      final tts = FakeTts();
      final container = makeContainer(tts, buildOverview());
      final provider = audioPlayerProvider('o1');
      container.listen(provider, (previous, next) {});
      await settle();

      final controller = container.read(provider.notifier);
      final before = tts.stopCalls;
      await controller.setVoice(tts.voices[1]);

      expect(tts.stopCalls, greaterThan(before));
      expect(tts.currentVoice, tts.voices[1]);
      expect(container.read(provider).voice?.name, 'en-us-x-b');
    });

    test('reports an error when the engine will not start', () async {
      final tts = FakeTts()..initializeResult = false;
      final container = makeContainer(tts, buildOverview());
      final provider = audioPlayerProvider('o1');
      container.listen(provider, (previous, next) {});
      await settle();

      expect(container.read(provider).error, isNotNull);
    });

    test('play does nothing when the engine is unavailable', () async {
      final tts = FakeTts()..initializeResult = false;
      final container = makeContainer(tts, buildOverview());
      final provider = audioPlayerProvider('o1');
      container.listen(provider, (previous, next) {});
      await settle();

      await container.read(provider.notifier).play();
      expect(tts.spoken, isEmpty);
    });
  });
}


