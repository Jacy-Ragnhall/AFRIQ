import '../models/audio_overview.dart';

/// Storage-agnostic contract for audio overviews and their scripts.
abstract interface class AudioRepository {
  /// Live list of a notebook's overviews. Segments are not loaded — list rows
  /// only need the metadata.
  Stream<List<AudioOverview>> watchOverviews(String notebookId);

  /// One overview with its full script, in playback order.
  Future<AudioOverview?> findWithSegments(String overviewId);

  /// Inserts an overview and its script in one transaction.
  Future<void> createWithSegments(AudioOverview overview);

  Future<void> deleteOverview(String overviewId);
}
