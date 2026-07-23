import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

/// A selectable narration voice.
@immutable
class TtsVoice {
  const TtsVoice({
    required this.name,
    required this.locale,
    required this.label,
  });

  /// Engine-specific identifier, passed back to select this voice.
  final String name;

  /// BCP-47 locale, always an American English tag in AFRIQ.
  final String locale;

  /// Friendly name shown to a student, e.g. "Voice 2".
  final String label;

  /// The pair the platform expects when selecting a voice.
  Map<String, String> toPlatformMap() => {'name': name, 'locale': locale};

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TtsVoice && other.name == name && other.locale == locale;

  @override
  int get hashCode => Object.hash(name, locale);
}

/// Speech engine seam.
///
/// An interface rather than using [FlutterTts] directly so the player's logic
/// â€” advancing segments, pausing, skipping â€” can be tested without a device
/// and without a real speech engine.
abstract interface class TtsService {
  /// Prepares the engine. Returns false when no usable voice exists, which is
  /// a real possibility on stripped-down Android builds.
  Future<bool> initialize({String languageCode = 'en'});

  /// Speaks [text]. Completes when the utterance finishes, is stopped, or
  /// fails â€” never hangs.
  Future<void> speak(String text);

  Future<void> stop();

  Future<void> pause();

  /// Sets the reading pace as a multiplier of normal speech.
  Future<void> setSpeed(double multiplier);

  /// American English voices installed on this device.
  ///
  /// Empty when the engine exposes no voices, in which case the caller should
  /// fall back to the engine default rather than blocking playback.
  Future<List<TtsVoice>> americanVoices();

  /// Selects a voice for subsequent utterances.
  Future<void> setVoice(TtsVoice voice);

  void dispose();
}

/// [TtsService] backed by the platform's built-in speech engine.
class PlatformTtsService implements TtsService {
  PlatformTtsService([FlutterTts? tts]) : _tts = tts ?? FlutterTts();

  final FlutterTts _tts;

  /// Android and iOS both treat 0.5 as a normal pace on their 0..1 scale, so
  /// user-facing multipliers are applied around that midpoint.
  static const double _normalRate = 0.5;

  bool _initialized = false;

  @override
  Future<bool> initialize({String languageCode = 'en'}) async {
    if (_initialized) return true;

    try {
      // Make speak() complete only when the utterance is actually finished,
      // which is what lets the player await a segment before advancing.
      await _tts.awaitSpeakCompletion(true);
      await _tts.setSpeechRate(_normalRate);
      await _tts.setVolume(1);
      await _tts.setPitch(1);

      // AFRIQ narrates in American English regardless of the content language:
      // the user asked for a consistent US accent, and en-US is also the voice
      // most reliably installed on Android handsets sold in Cameroon.
      final available = await _tts.isLanguageAvailable(usLocale);
      if (available == true) {
        await _tts.setLanguage(usLocale);
      }

      _initialized = true;
      return true;
    } catch (_) {
      return false;
    }
  }

  /// The one narration locale AFRIQ uses.
  static const String usLocale = 'en-US';

  @override
  Future<List<TtsVoice>> americanVoices() async {
    final List<Object?> raw;
    try {
      final result = await _tts.getVoices;
      if (result is! List) return const [];
      raw = result;
    } catch (_) {
      return const [];
    }

    final voices = <TtsVoice>[];
    for (final entry in raw) {
      if (entry is! Map) continue;
      final name = entry['name'];
      final locale = entry['locale'];
      if (name is! String || locale is! String) continue;

      // en-US only. Android reports locales in several shapes (en-US, en_US,
      // en-us), so the comparison is normalised rather than exact.
      final normalised = locale.replaceAll('_', '-').toLowerCase();
      if (normalised != 'en-us') continue;

      // Network voices sound better but silently fail with no connection,
      // which is the wrong default for students on intermittent data.
      final isNetworkVoice = entry['network_required'] == '1' ||
          entry['network_required'] == 1 ||
          name.contains('network');
      if (isNetworkVoice) continue;

      voices.add(TtsVoice(name: name, locale: locale, label: name));
    }

    // Engine voice names are opaque strings like "en-us-x-tpf-local", so they
    // are numbered for the UI instead of shown raw.
    voices.sort((a, b) => a.name.compareTo(b.name));
    return [
      for (var i = 0; i < voices.length; i++)
        TtsVoice(
          name: voices[i].name,
          locale: voices[i].locale,
          label: 'Voice ${i + 1}',
        ),
    ];
  }

  @override
  Future<void> setVoice(TtsVoice voice) async {
    try {
      await _tts.setVoice(voice.toPlatformMap());
    } catch (_) {
      // An unavailable voice leaves the previous one active, which is better
      // than failing playback outright.
    }
  }

  @override
  Future<void> speak(String text) async {
    if (text.trim().isEmpty) return;
    // A failed utterance must not stall the whole overview, so errors are
    // swallowed here and surfaced as the segment simply finishing.
    try {
      await _tts.speak(text);
    } catch (_) {
      return;
    }
  }

  @override
  Future<void> stop() async {
    try {
      await _tts.stop();
    } catch (_) {
      // Stopping an idle engine is not an error worth surfacing.
    }
  }

  @override
  Future<void> pause() async {
    try {
      await _tts.pause();
    } catch (_) {
      // Not every Android engine implements pause; stop() is the fallback the
      // player already applies.
      await stop();
    }
  }

  @override
  Future<void> setSpeed(double multiplier) async {
    final rate = (_normalRate * multiplier).clamp(0.0, 1.0);
    try {
      await _tts.setSpeechRate(rate);
    } catch (_) {
      // A rejected rate leaves the previous one in place, which is fine.
    }
  }

  @override
  void dispose() {
    _tts.stop();
  }
}
