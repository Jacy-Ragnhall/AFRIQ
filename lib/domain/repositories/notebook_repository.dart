import '../models/notebook.dart';

/// Storage-agnostic contract for notebooks.
///
/// The app codes against this interface only. Today it is backed by Drift on
/// the device; when Supabase arrives the implementation changes and nothing
/// above this layer moves. That is the whole point of the seam.
abstract interface class NotebookRepository {
  /// Live list of notebooks, newest activity first.
  ///
  /// A stream rather than a future so the home screen updates itself when a
  /// source finishes extracting in the background.
  Stream<List<Notebook>> watchNotebooks({bool includeArchived = false});

  /// Live single notebook, or null once it is deleted.
  Stream<Notebook?> watchNotebook(String id);

  Future<Notebook?> findById(String id);

  /// Inserts a new notebook. The caller supplies a fully-built [Notebook],
  /// id included, so ids stay generated in one place rather than differing
  /// between the local and remote implementations.
  Future<void> create(Notebook notebook);

  /// Updates an existing notebook, stamping [Notebook.updatedAt].
  Future<void> save(Notebook notebook);

  /// Deletes the notebook, its sources, their extracted text, and any files
  /// those sources own. Implementations must leave no orphaned files.
  Future<void> delete(String id);

  Future<void> setArchived(String id, {required bool archived});
}
