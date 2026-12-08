import '../models/source.dart';

/// Storage-agnostic contract for sources and their extracted text.
abstract interface class SourceRepository {
  /// Live list of the sources in a notebook, oldest first.
  Stream<List<Source>> watchSources(String notebookId);

  /// One-shot read of a notebook's sources, oldest first.
  Future<List<Source>> listSources(String notebookId);

  /// Looks up a single source by id, or null if it no longer exists.
  Future<Source?> findById(String id);

  /// Inserts or updates a source's metadata row (not its body text — see
  /// [writeText]).
  Future<void> save(Source source);

  /// Deletes the source, its extracted text and its file on disk.
  Future<void> delete(String id);

  /// Reads the extracted body text.
  ///
  /// Separate from [findById] because the body can be megabytes and must
  /// never be loaded just to render a list row.
  Future<String?> readText(String sourceId);

  /// Stores extracted text and updates the source's char count in one
  /// transaction, so a row can never claim text it does not have.
  Future<void> writeText(String sourceId, String content);

  /// Concatenated text of every ready source in a notebook, for feeding the
  /// generators. [maxChars] truncates to keep prompt size bounded.
  Future<String> readNotebookText(String notebookId, {int maxChars = 120000});
}
