import 'package:afriq/data/local/database.dart';
import 'package:afriq/data/local/mappers.dart';
import 'package:afriq/domain/models/notebook.dart';
import 'package:afriq/domain/models/source.dart';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

/// Exercises the real schema against an in-memory SQLite database.
///
/// Repositories are not used directly here because they need a StoragePaths,
/// which requires platform channels; these tests cover the schema, the
/// mappers, cascade behaviour and the aggregate query those repositories rely
/// on.
void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  Notebook makeNotebook({String id = 'n1', String title = 'Biology'}) {
    final now = DateTime(2026, 7, 23);
    return Notebook(id: id, title: title, createdAt: now, updatedAt: now);
  }

  Source makeSource({
    required String id,
    String notebookId = 'n1',
    SourceStatus status = SourceStatus.ready,
  }) {
    final now = DateTime(2026, 7, 23);
    return Source(
      id: id,
      notebookId: notebookId,
      title: 'Source $id',
      kind: SourceKind.file,
      status: status,
      createdAt: now,
      updatedAt: now,
    );
  }

  test('a notebook round-trips through the mappers unchanged', () async {
    final original = makeNotebook();
    await db.into(db.notebooks).insert(original.toCompanion());

    final row = await db.select(db.notebooks).getSingle();
    final restored = row.toDomain();

    expect(restored.id, original.id);
    expect(restored.title, original.title);
    expect(restored.examTrack, original.examTrack);
    expect(restored.languageCode, original.languageCode);
    expect(restored.archived, isFalse);
  });

  test('deleting a notebook cascades to its sources and their text', () async {
    await db.into(db.notebooks).insert(makeNotebook().toCompanion());
    await db.into(db.sources).insert(makeSource(id: 's1').toCompanion());
    await db.into(db.sourceTexts).insert(
          SourceTextsCompanion.insert(sourceId: 's1', content: 'mitochondria'),
        );

    expect(await db.select(db.sources).get(), hasLength(1));
    expect(await db.select(db.sourceTexts).get(), hasLength(1));

    await (db.delete(db.notebooks)..where((t) => t.id.equals('n1'))).go();

    // Relies on PRAGMA foreign_keys = ON being set in beforeOpen â€” without
    // it SQLite silently ignores the cascade and orphans these rows.
    expect(await db.select(db.sources).get(), isEmpty);
    expect(await db.select(db.sourceTexts).get(), isEmpty);
  });

  test('grouped aggregate counts total and ready sources per notebook',
      () async {
    await db.into(db.notebooks).insert(makeNotebook().toCompanion());
    await db.into(db.notebooks).insert(
          makeNotebook(id: 'n2', title: 'Chemistry').toCompanion(),
        );

    await db.into(db.sources).insert(makeSource(id: 's1').toCompanion());
    await db.into(db.sources).insert(
          makeSource(id: 's2', status: SourceStatus.extracting).toCompanion(),
        );
    await db.into(db.sources).insert(
          makeSource(id: 's3', status: SourceStatus.failed).toCompanion(),
        );
    await db
        .into(db.sources)
        .insert(makeSource(id: 's4', notebookId: 'n2').toCompanion());

    final total = db.sources.id.count();
    final ready = db.sources.id.count(
      filter: db.sources.status.equals(SourceStatus.ready.wireName),
    );

    final query = db.selectOnly(db.sources)
      ..addColumns([db.sources.notebookId, total, ready])
      ..groupBy([db.sources.notebookId]);

    final counts = {
      for (final row in await query.get())
        row.read(db.sources.notebookId)!: (
          total: row.read(total) ?? 0,
          ready: row.read(ready) ?? 0,
        ),
    };

    expect(counts['n1']?.total, 3);
    expect(counts['n1']?.ready, 1); // s2 extracting and s3 failed excluded
    expect(counts['n2']?.total, 1);
    expect(counts['n2']?.ready, 1);
  });

  test('notebook text join concatenates only ready sources in order',
      () async {
    await db.into(db.notebooks).insert(makeNotebook().toCompanion());

    await db.into(db.sources).insert(makeSource(id: 's1').toCompanion());
    await db.into(db.sourceTexts).insert(
          SourceTextsCompanion.insert(sourceId: 's1', content: 'ready text'),
        );

    await db.into(db.sources).insert(
          makeSource(id: 's2', status: SourceStatus.failed).toCompanion(),
        );
    await db.into(db.sourceTexts).insert(
          SourceTextsCompanion.insert(sourceId: 's2', content: 'failed text'),
        );

    final query = db.select(db.sources).join([
      innerJoin(db.sourceTexts, db.sourceTexts.sourceId.equalsExp(db.sources.id)),
    ])
      ..where(
        db.sources.notebookId.equals('n1') &
            db.sources.status.equals(SourceStatus.ready.wireName),
      );

    final rows = await query.get();
    expect(rows, hasLength(1));
    expect(rows.single.readTable(db.sourceTexts).content, 'ready text');
  });

  test('writing text updates the char count in the same transaction',
      () async {
    await db.into(db.notebooks).insert(makeNotebook().toCompanion());
    await db.into(db.sources).insert(makeSource(id: 's1').toCompanion());

    const content = 'The mitochondrion is the powerhouse of the cell.';

    await db.transaction(() async {
      await db.into(db.sourceTexts).insertOnConflictUpdate(
            SourceTextsCompanion.insert(sourceId: 's1', content: content),
          );
      await (db.update(db.sources)..where((t) => t.id.equals('s1'))).write(
        SourcesCompanion(charCount: Value(content.length)),
      );
    });

    final row = await db.select(db.sources).getSingle();
    expect(row.charCount, content.length);
  });
}
