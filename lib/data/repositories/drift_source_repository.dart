import 'package:drift/drift.dart';

import '../../domain/models/source.dart';
import '../../domain/repositories/source_repository.dart';
import '../local/database.dart';
import '../local/mappers.dart';
import '../local/storage_paths.dart';

/// On-device implementation of [SourceRepository].
class DriftSourceRepository implements SourceRepository {
  DriftSourceRepository(this._db, this._paths);

  final AppDatabase _db;
  final StoragePaths _paths;

  @override
  Stream<List<Source>> watchSources(String notebookId) {
    final query = _db.select(_db.sources)
      ..where((t) => t.notebookId.equals(notebookId))
      ..orderBy([(t) => OrderingTerm.asc(t.createdAt)]);
    return query.watch().map((rows) => rows.map((r) => r.toDomain()).toList());
  }

  @override
  Future<List<Source>> listSources(String notebookId) async {
    final query = _db.select(_db.sources)
      ..where((t) => t.notebookId.equals(notebookId))
      ..orderBy([(t) => OrderingTerm.asc(t.createdAt)]);
    final rows = await query.get();
    return rows.map((r) => r.toDomain()).toList();
  }

  @override
  Future<Source?> findById(String id) async {
    final query = _db.select(_db.sources)..where((t) => t.id.equals(id));
    return (await query.getSingleOrNull())?.toDomain();
  }

  @override
  Future<void> save(Source source) async {
    await _db.into(_db.sources).insertOnConflictUpdate(source.toCompanion());
    await _touchNotebook(source.notebookId);
  }

  @override
  Future<void> delete(String id) async {
    final row = await (_db.select(_db.sources)..where((t) => t.id.equals(id)))
        .getSingleOrNull();
    if (row == null) return;

    await (_db.delete(_db.sources)..where((t) => t.id.equals(id))).go();
    // File deletion happens after the row is gone, so a crash in between
    // leaves an orphaned file rather than a row pointing at nothing.
    await _paths.deleteRelative(row.storagePath);
    await _touchNotebook(row.notebookId);
  }

  @override
  Future<String?> readText(String sourceId) async {
    final query = _db.select(_db.sourceTexts)
      ..where((t) => t.sourceId.equals(sourceId));
    return (await query.getSingleOrNull())?.content;
  }

  @override
  Future<void> writeText(String sourceId, String content) async {
    // One transaction so a source can never advertise a char count for text
    // that was not stored.
    await _db.transaction(() async {
      await _db.into(_db.sourceTexts).insertOnConflictUpdate(
            SourceTextsCompanion.insert(
              sourceId: sourceId,
              content: content,
            ),
          );
      await (_db.update(_db.sources)..where((t) => t.id.equals(sourceId)))
          .write(
        SourcesCompanion(
          charCount: Value(content.length),
          updatedAt: Value(DateTime.now()),
        ),
      );
    });
  }

  @override
  Future<String> readNotebookText(
    String notebookId, {
    int maxChars = 120000,
  }) async {
    // Join so one query returns the text of every ready source in order,
    // instead of N round trips.
    final query = _db.select(_db.sources).join([
      innerJoin(
        _db.sourceTexts,
        _db.sourceTexts.sourceId.equalsExp(_db.sources.id),
      ),
    ]);
    // A joined statement's where() takes a bare expression, not a lambda.
    query
      ..where(
        _db.sources.notebookId.equals(notebookId) &
            _db.sources.status.equals(SourceStatus.ready.wireName),
      )
      ..orderBy([OrderingTerm.asc(_db.sources.createdAt)]);

    final rows = await query.get();

    final buffer = StringBuffer();
    for (final row in rows) {
      final source = row.readTable(_db.sources);
      final text = row.readTable(_db.sourceTexts).content;

      // Label each block so a generated quiz can attribute a question to the
      // source it came from.
      buffer
        ..writeln('### ${source.title}')
        ..writeln()
        ..writeln(text)
        ..writeln();

      if (buffer.length >= maxChars) break;
    }

    final combined = buffer.toString();
    return combined.length <= maxChars
        ? combined
        : combined.substring(0, maxChars);
  }

  /// Bumps the parent notebook so notebook lists re-sort by real activity.
  Future<void> _touchNotebook(String notebookId) async {
    await (_db.update(_db.notebooks)..where((t) => t.id.equals(notebookId)))
        .write(NotebooksCompanion(updatedAt: Value(DateTime.now())));
  }
}
