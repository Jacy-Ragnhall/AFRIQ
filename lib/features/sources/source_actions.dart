import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../domain/models/source.dart';

/// Write-side operations for sources.
class SourceActions {
  const SourceActions(this._ref);

  final Ref _ref;

  /// Opens the picker and imports everything chosen, sequentially.
  ///
  /// Sequential rather than parallel on purpose: each import parses a whole
  /// document on a background isolate, and three of those at once will stall
  /// a low-end phone. Returns the number of files imported (0 if cancelled).
  Future<int> addFiles(String notebookId) async {
    final service = _ref.read(sourceIngestionServiceProvider);
    final picked = await service.pickFiles();
    if (picked.isEmpty) return 0;

    for (final file in picked) {
      await service.addFile(notebookId: notebookId, picked: file);
    }
    return picked.length;
  }

  Future<Source> addLink(String notebookId, String url, {String? title}) {
    return _ref
        .read(sourceIngestionServiceProvider)
        .addLink(notebookId: notebookId, url: url, title: title);
  }

  Future<Source> addText(
    String notebookId, {
    required String title,
    required String body,
  }) {
    return _ref
        .read(sourceIngestionServiceProvider)
        .addText(notebookId: notebookId, title: title, body: body);
  }

  Future<Source> retry(Source source) {
    return _ref.read(sourceIngestionServiceProvider).retry(source);
  }

  // delete and readText skip the ingestion service and go straight to the
  // repository: there is nothing to parse or extract, only a stored row to
  // remove or read back.
  Future<void> delete(String sourceId) {
    return _ref.read(sourceRepositoryProvider).delete(sourceId);
  }

  Future<String?> readText(String sourceId) {
    return _ref.read(sourceRepositoryProvider).readText(sourceId);
  }
}

final sourceActionsProvider = Provider<SourceActions>(
  (ref) => SourceActions(ref),
);
