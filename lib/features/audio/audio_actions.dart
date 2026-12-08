import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../domain/models/audio_overview.dart';
import '../../domain/models/notebook.dart';

/// Write-side operations for audio overviews.
class AudioActions {
  const AudioActions(this._ref);

  final Ref _ref;

  /// Generates an overview. Throws [AiException] with a student-readable
  /// message on failure.
  Future<AudioOverview> generate(Notebook notebook, {int targetMinutes = 5}) {
    return _ref.read(audioGenerationServiceProvider).generate(
          notebook: notebook,
          targetMinutes: targetMinutes,
        );
  }

  /// Removes an overview and its generated audio.
  Future<void> delete(String overviewId) =>
      _ref.read(audioRepositoryProvider).deleteOverview(overviewId);
}

/// The write-side entry point for audio; read-side data comes from
/// [audioRepositoryProvider]'s streams instead.
final audioActionsProvider =
    Provider<AudioActions>((ref) => AudioActions(ref));
