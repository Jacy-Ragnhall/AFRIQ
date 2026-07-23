import 'package:flutter/foundation.dart';

/// One spoken chunk of an audio overview.
///
/// The script is stored as segments rather than one block of text so playback
/// can highlight the current line, skip forward and back, and resume where it
/// stopped â€” none of which is possible with a single `speak()` call.
@immutable
class AudioSegment {
  const AudioSegment({
    required this.id,
    required this.overviewId,
    required this.position,
    required this.text,
    this.label,
  });

  final String id;
  final String overviewId;

  /// Order within the script.
  final int position;

  final String text;

  /// Optional section name, e.g. "Why it matters". Used for navigation.
  final String? label;

  /// Rough spoken length at a normal reading pace.
  ///
  /// 150 words per minute is the usual estimate for clear narration; this is
  /// only ever shown as an approximation.
  Duration get estimatedDuration {
    final words = text.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length;
    final seconds = (words / 150 * 60).ceil();
    return Duration(seconds: seconds < 1 ? 1 : seconds);
  }
}

/// A spoken explainer generated from a notebook.
///
/// AFRIQ stores the script, not an audio file: the phone's own text-to-speech
/// reads it on demand. That keeps overviews free, instant to replay, and
/// usable with no connection â€” which matters more to the students this is for
/// than a natural-sounding voice does.
@immutable
class AudioOverview {
  const AudioOverview({
    required this.id,
    required this.notebookId,
    required this.title,
    required this.createdAt,
    required this.updatedAt,
    this.generatedBy,
    this.languageCode = 'en',
    this.segments = const [],
  });

  final String id;
  final String notebookId;
  final String title;

  final String? generatedBy;
  final String languageCode;

  /// The script, in order. Populated when the overview is opened; empty in
  /// list views, where only the metadata is needed.
  final List<AudioSegment> segments;

  final DateTime createdAt;
  final DateTime updatedAt;

  bool get isOfflineGenerated => generatedBy == 'Offline generator';

  int get segmentCount => segments.length;

  Duration get estimatedDuration => segments.fold(
        Duration.zero,
        (total, s) => total + s.estimatedDuration,
      );

  /// "About 4 min", for list rows.
  String get durationLabel {
    final minutes = (estimatedDuration.inSeconds / 60).round();
    if (minutes < 1) return 'Under a minute';
    return 'About $minutes min';
  }

  AudioOverview copyWith({
    String? title,
    List<AudioSegment>? segments,
    DateTime? updatedAt,
  }) {
    return AudioOverview(
      id: id,
      notebookId: notebookId,
      title: title ?? this.title,
      generatedBy: generatedBy,
      languageCode: languageCode,
      segments: segments ?? this.segments,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AudioOverview &&
          other.id == id &&
          other.title == title &&
          other.segments.length == segments.length;

  @override
  int get hashCode => Object.hash(id, title, segments.length);
}
