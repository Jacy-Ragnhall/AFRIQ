import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../app/providers.dart';
import '../../domain/models/exam_track.dart';
import '../../domain/models/notebook.dart';

/// Write-side operations for notebooks.
///
/// Reads go through the stream providers; this exists so screens never talk
/// to a repository directly and every mutation has one place to live.
class NotebookActions {
  const NotebookActions(this._ref);

  final Ref _ref;

  static const _uuid = Uuid();

  Future<Notebook> create({
    required String title,
    String? subject,
    ExamTrack examTrack = ExamTrack.other,
    String? description,
  }) async {
    final now = DateTime.now();
    final notebook = Notebook(
      id: _uuid.v4(),
      title: title.trim().isEmpty ? 'Untitled notebook' : title.trim(),
      description: description?.trim(),
      subject: subject?.trim().isEmpty ?? true ? null : subject!.trim(),
      examTrack: examTrack,
      // Content language follows the exam by default: GCE papers are English,
      // most concours are francophone.
      languageCode: examTrack.isAnglophoneByDefault ? 'en' : 'fr',
      createdAt: now,
      updatedAt: now,
    );

    await _ref.read(notebookRepositoryProvider).create(notebook);
    return notebook;
  }

  Future<void> rename(Notebook notebook, String title) {
    return _ref.read(notebookRepositoryProvider).save(
          notebook.copyWith(title: title.trim()),
        );
  }

  Future<void> update(Notebook notebook) {
    return _ref.read(notebookRepositoryProvider).save(notebook);
  }

  Future<void> delete(String id) {
    return _ref.read(notebookRepositoryProvider).delete(id);
  }

  Future<void> setArchived(String id, {required bool archived}) {
    return _ref
        .read(notebookRepositoryProvider)
        .setArchived(id, archived: archived);
  }
}

final notebookActionsProvider = Provider<NotebookActions>(
  (ref) => NotebookActions(ref),
);
