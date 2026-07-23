import 'package:drift/drift.dart';

import '../../domain/models/audio_overview.dart';
import '../../domain/repositories/audio_repository.dart';
import '../local/database.dart';
import '../local/mappers.dart';

/// On-device implementation of [AudioRepository].
class DriftAudioRepository implements AudioRepository {
  DriftAudioRepository(this._db);

  final AppDatabase _db;

  @override
  Stream<List<AudioOverview>> watchOverviews(String notebookId) {
    final query = _db.select(_db.audioOverviews)
      ..where((t) => t.notebookId.equals(notebookId))
      ..orderBy([(t) => OrderingTerm.desc(t.updatedAt)]);

    // Segments are needed for the duration estimate on list rows, so they are
    // fetched in one grouped query rather than one query per overview.
    return query.watch().asyncMap((rows) async {
      if (rows.isEmpty) return <AudioOverview>[];

      final ids = rows.map((r) => r.id).toList();
      final segmentQuery = _db.select(_db.audioSegments)
        ..where((t) => t.overviewId.isIn(ids))
        ..orderBy([(t) => OrderingTerm.asc(t.position)]);
      final segmentRows = await segmentQuery.get();

      final byOverview = <String, List<AudioSegment>>{};
      for (final row in segmentRows) {
        byOverview.putIfAbsent(row.overviewId, () => []).add(row.toDomain());
      }

      return rows
          .map((row) => row.toDomain(segments: byOverview[row.id] ?? const []))
          .toList();
    });
  }

  @override
  Future<AudioOverview?> findWithSegments(String overviewId) async {
    final row = await (_db.select(_db.audioOverviews)
          ..where((t) => t.id.equals(overviewId)))
        .getSingleOrNull();
    if (row == null) return null;

    final segmentQuery = _db.select(_db.audioSegments)
      ..where((t) => t.overviewId.equals(overviewId))
      ..orderBy([(t) => OrderingTerm.asc(t.position)]);
    final segments = (await segmentQuery.get())
        .map((r) => r.toDomain())
        .toList();

    return row.toDomain(segments: segments);
  }

  @override
  Future<void> createWithSegments(AudioOverview overview) async {
    await _db.transaction(() async {
      await _db.into(_db.audioOverviews).insert(overview.toCompanion());
      await _db.batch((batch) {
        batch.insertAll(
          _db.audioSegments,
          overview.segments.map((s) => s.toCompanion()).toList(),
        );
      });
      await (_db.update(_db.notebooks)
            ..where((t) => t.id.equals(overview.notebookId)))
          .write(NotebooksCompanion(updatedAt: Value(DateTime.now())));
    });
  }

  @override
  Future<void> deleteOverview(String overviewId) async {
    // Segments cascade via the foreign key.
    await (_db.delete(_db.audioOverviews)
          ..where((t) => t.id.equals(overviewId)))
        .go();
  }
}
