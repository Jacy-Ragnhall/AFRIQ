import 'package:drift/drift.dart';

import '../../domain/models/notebook.dart';
import '../../domain/models/source.dart';
import '../../domain/repositories/notebook_repository.dart';
import '../local/database.dart';
import '../local/mappers.dart';
import '../local/storage_paths.dart';

/// On-device implementation of [NotebookRepository].
///
/// When Supabase arrives this class gains a sibling rather than a rewrite —
/// the interface is what the app depends on.
class DriftNotebookRepository implements NotebookRepository {
  DriftNotebookRepository(this._db, this._paths);

  final AppDatabase _db;
  final StoragePaths _paths;

  @override
  Stream<List<Notebook>> watchNotebooks({bool includeArchived = false}) {
    // Counting sources per notebook in Dart would mean one query per row.
    // Instead: one grouped aggregate query for the counts, combined with the
    // notebook stream. Both streams re-fire on any write to either table.
    final notebooksQuery = _db.select(_db.notebooks)
      ..where((t) => includeArchived ? const Constant(true) : t.archived.equals(false))
      ..orderBy([(t) => OrderingTerm.desc(t.updatedAt)]);

    return notebooksQuery.watch().asyncMap((rows) async {
      final counts = await _sourceCounts();
      return rows.map((row) {
        final c = counts[row.id];
        return row.toDomain(
          sourceCount: c?.total ?? 0,
          readySourceCount: c?.ready ?? 0,
        );
      }).toList();
    });
  }

  @override
  Stream<Notebook?> watchNotebook(String id) {
    final query = _db.select(_db.notebooks)..where((t) => t.id.equals(id));
    return query.watchSingleOrNull().asyncMap((row) async {
      if (row == null) return null;
      final counts = await _sourceCounts(notebookId: id);
      final c = counts[id];
      return row.toDomain(
        sourceCount: c?.total ?? 0,
        readySourceCount: c?.ready ?? 0,
      );
    });
  }

  /// Per-notebook total and ready source counts in a single grouped query.
  Future<Map<String, ({int total, int ready})>> _sourceCounts({
    String? notebookId,
  }) async {
    final total = _db.sources.id.count();
    // COUNT with a filter clause gives both numbers from one scan.
    final ready = _db.sources.id.count(
      filter: _db.sources.status.equals(SourceStatus.ready.wireName),
    );

    // selectOnly selects no columns by default — exactly right for an
    // aggregate. Note a JoinedSelectStatement's where() takes a bare
    // expression, not a lambda.
    final query = _db.selectOnly(_db.sources)
      ..addColumns([_db.sources.notebookId, total, ready])
      ..groupBy([_db.sources.notebookId]);

    if (notebookId != null) {
      query.where(_db.sources.notebookId.equals(notebookId));
    }

    final rows = await query.get();
    return {
      for (final row in rows)
        row.read(_db.sources.notebookId)!: (
          // read() is nullable even for a COUNT expression.
          total: row.read(total) ?? 0,
          ready: row.read(ready) ?? 0,
        ),
    };
  }

  @override
  Future<Notebook?> findById(String id) async {
    final query = _db.select(_db.notebooks)..where((t) => t.id.equals(id));
    final row = await query.getSingleOrNull();
    if (row == null) return null;
    final counts = await _sourceCounts(notebookId: id);
    final c = counts[id];
    return row.toDomain(
      sourceCount: c?.total ?? 0,
      readySourceCount: c?.ready ?? 0,
    );
  }

  @override
  Future<void> create(Notebook notebook) async {
    await _db.into(_db.notebooks).insert(notebook.toCompanion());
  }

  @override
  Future<void> save(Notebook notebook) async {
    await _db.into(_db.notebooks).insertOnConflictUpdate(
          notebook.copyWith(updatedAt: DateTime.now()).toCompanion(),
        );
  }

  @override
  Future<void> delete(String id) async {
    // Files are not part of the transaction, so collect the paths first and
    // delete them after the rows are gone. Deleting a file whose row still
    // exists would leave a source pointing at nothing.
    final sourceQuery = _db.select(_db.sources)
      ..where((t) => t.notebookId.equals(id));
    final rows = await sourceQuery.get();

    await (_db.delete(_db.notebooks)..where((t) => t.id.equals(id))).go();

    for (final row in rows) {
      await _paths.deleteRelative(row.storagePath);
    }
  }

  @override
  Future<void> setArchived(String id, {required bool archived}) async {
    await (_db.update(_db.notebooks)..where((t) => t.id.equals(id))).write(
      NotebooksCompanion(
        archived: Value(archived),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }
}
