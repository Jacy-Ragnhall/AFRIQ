import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../app/providers.dart';
import '../../data/services/tts_service.dart';
import '../../domain/models/audio_overview.dart';

/// State of the audio overview player.
@immutable
class AudioPlayerState {
  const AudioPlayerState({
    required this.overview,
    required this.index,
    required this.playing,
    required this.speed,
    this.loading = false,
    this.error,
    this.voices = const [],
    this.voice,
  });

  const AudioPlayerState.loading()
      : overview = null,
        index = 0,
        playing = false,
        speed = 1,
        loading = true,
        error = null,
        voices = const [],
        voice = null;

  final AudioOverview? overview;

  /// Which segment is current.
  final int index;

  final bool playing;

  /// Reading pace as a multiplier of normal speech.
  final double speed;

  final bool loading;

  /// Set when the device has no usable speech engine.
  final String? error;

  /// American English voices this device offers. Empty when the engine
  /// exposes none, in which case its default voice is used.
  final List<TtsVoice> voices;

  /// The selected voice, or null while the engine default is in use.
  final TtsVoice? voice;

  List<AudioSegment> get segments => overview?.segments ?? const [];

  AudioSegment? get current =>
      index >= 0 && index < segments.length ? segments[index] : null;

  int get total => segments.length;

  bool get isEmpty => !loading && segments.isEmpty;

  double get progress => total == 0 ? 0 : (index + 1) / total;

  bool get hasNext => index < total - 1;
  bool get hasPrevious => index > 0;

  AudioPlayerState copyWith({
    AudioOverview? overview,
    int? index,
    bool? playing,
    double? speed,
    bool? loading,
    String? error,
    bool clearError = false,
    List<TtsVoice>? voices,
    TtsVoice? voice,
  }) {
    return AudioPlayerState(
      overview: overview ?? this.overview,
      index: index ?? this.index,
      playing: playing ?? this.playing,
      speed: speed ?? this.speed,
      loading: loading ?? this.loading,
      error: clearError ? null : (error ?? this.error),
      voices: voices ?? this.voices,
      voice: voice ?? this.voice,
    );
  }
}

/// Drives playback of one audio overview.
///
/// Speaking is sequential: each segment is awaited, then the next begins. A
/// generation counter guards against a stale utterance from a previous
/// play/skip advancing the wrong segment — without it, tapping skip twice
/// quickly leaves two loops running and the script jumps around.
class AudioPlayerController extends Notifier<AudioPlayerState> {
  AudioPlayerController(this.overviewId);

  final String overviewId;

  /// Incremented on every action that invalidates an in-flight utterance.
  int _generation = 0;

  /// Set once the controller is disposed. The speak loop checks it after every
  /// await, because `ref.mounted` alone has proved insufficient — an utterance
  /// already handed to the engine keeps talking otherwise.
  bool _disposed = false;

  @override
  AudioPlayerState build() {
    // Resolved up front and captured: Riverpod forbids touching `ref` inside a
    // lifecycle callback, so onDispose must close over the instance instead of
    // reading the provider when it fires.
    final tts = ref.read(ttsServiceProvider);
    ref.onDispose(() {
      _disposed = true;
      _generation++;
      // Not awaited: onDispose is synchronous, and the engine stops as soon as
      // the call is dispatched.
      tts.stop();
    });
    _load();
    return const AudioPlayerState.loading();
  }

  /// True when this run has been superseded or the controller is gone.
  bool _isStale(int generation) =>
      _disposed || !ref.mounted || _generation != generation;

  Future<void> _load() async {
    final overview =
        await ref.read(audioRepositoryProvider).findWithSegments(overviewId);
    if (!ref.mounted) return;

    final tts = ref.read(ttsServiceProvider);
    final ready = await tts.initialize(
      languageCode: overview?.languageCode ?? 'en',
    );
    if (!ref.mounted) return;

    // Voice list and saved preference are only meaningful once the engine
    // initialised, so they are fetched after that check.
    var voices = const <TtsVoice>[];
    TtsVoice? selected;
    if (ready) {
      voices = await tts.americanVoices();
      selected = await _restoreVoice(voices);
      if (selected != null) await tts.setVoice(selected);
    }
    if (!ref.mounted) return;

    state = AudioPlayerState(
      overview: overview,
      index: 0,
      playing: false,
      speed: 1,
      voices: voices,
      voice: selected,
      error: ready
          ? null
          : 'This phone has no speech voice installed. Install a '
              'text-to-speech voice in your device settings, or read the '
              'script below instead.',
    );
  }

  static const String _voicePrefKey = 'afriq.tts.voice';

  /// Reads the saved voice, falling back to the first available one.
  ///
  /// A saved voice can vanish when the user changes speech engine, so the
  /// stored name is matched against what the device currently offers rather
  /// than trusted.
  Future<TtsVoice?> _restoreVoice(List<TtsVoice> voices) async {
    if (voices.isEmpty) return null;
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedName = prefs.getString(_voicePrefKey);
      if (savedName != null) {
        for (final v in voices) {
          if (v.name == savedName) return v;
        }
      }
    } catch (_) {
      // Preferences being unavailable is not worth failing playback over.
    }
    return voices.first;
  }

  /// Switches narration voice and remembers the choice.
  Future<void> setVoice(TtsVoice voice) async {
    final wasPlaying = state.playing;

    // Stop first: a voice change mid-utterance is ignored by the engine.
    _generation++;
    await ref.read(ttsServiceProvider).stop();
    if (_disposed || !ref.mounted) return;

    await ref.read(ttsServiceProvider).setVoice(voice);
    if (_disposed || !ref.mounted) return;

    state = state.copyWith(voice: voice, playing: false);

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_voicePrefKey, voice.name);
    } catch (_) {
      // A failed save just means the choice is not remembered next time.
    }

    if (_disposed || !ref.mounted) return;
    // Replay the current segment so the new voice is immediately audible.
    if (wasPlaying) await play();
  }

  // --- Playback ---

  Future<void> play() async {
    if (state.playing || state.segments.isEmpty || state.error != null) return;

    final generation = ++_generation;
    state = state.copyWith(playing: true);

    final tts = ref.read(ttsServiceProvider);
    await tts.setSpeed(state.speed);

    // Speak through to the end, stopping if anything invalidates this run.
    while (!_isStale(generation) && state.playing) {
      final segment = state.current;
      if (segment == null) break;

      await tts.speak(segment.text);

      // Re-check after the await: pause, skip or leaving the screen may have
      // happened while the engine was talking. Checking staleness before
      // touching `state` also avoids writing to a disposed notifier.
      if (_isStale(generation)) {
        await tts.stop();
        return;
      }
      if (!state.playing) return;

      if (!state.hasNext) {
        // Finished: stop at the last segment rather than looping.
        state = state.copyWith(playing: false);
        return;
      }
      state = state.copyWith(index: state.index + 1);
    }

    // Loop exited because the run was superseded — make sure nothing is still
    // being spoken.
    if (_isStale(generation)) await tts.stop();
  }

  Future<void> pause() async {
    if (!state.playing) return;
    _generation++;
    state = state.copyWith(playing: false);
    await ref.read(ttsServiceProvider).stop();
  }

  Future<void> togglePlay() => state.playing ? pause() : play();

  // --- Seeking & navigation ---

  /// Jumps to a segment. Resumes speaking from there if already playing.
  Future<void> seekTo(int index) async {
    if (index < 0 || index >= state.total) return;

    final wasPlaying = state.playing;
    _generation++;
    await ref.read(ttsServiceProvider).stop();
    if (_disposed || !ref.mounted) return;

    state = state.copyWith(index: index, playing: false);
    if (wasPlaying) await play();
  }

  Future<void> next() => seekTo(state.index + 1);

  Future<void> previous() => seekTo(state.index - 1);

  /// Restarts from the beginning.
  Future<void> restart() => seekTo(0);

  Future<void> setSpeed(double multiplier) async {
    state = state.copyWith(speed: multiplier);
    final tts = ref.read(ttsServiceProvider);
    await tts.setSpeed(multiplier);

    // The engine applies a new rate only to the next utterance, so a change
    // mid-playback needs the current segment restarted to take effect.
    if (state.playing) await seekTo(state.index);
  }
}

/// Auto-dispose is deliberate and load-bearing.
///
/// Riverpod 3 keeps providers alive by default. Without `isAutoDispose`, this
/// controller survives leaving the player screen, `ref.onDispose` never runs,
/// and the speech loop keeps reading the script aloud until the app is killed.
final audioPlayerProvider =
    NotifierProvider.family<AudioPlayerController, AudioPlayerState, String>(
  AudioPlayerController.new,
  isAutoDispose: true,
);
