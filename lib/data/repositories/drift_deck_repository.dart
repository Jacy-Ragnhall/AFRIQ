import 'package:drift/drift.dart';

import '../../domain/models/deck.dart';
import '../../domain/models/flashcard.dart';
import '../../domain/repositories/deck_repository.dart';
import '../local/database.dart';
import '../local/mappers.dart';

/// On-device implementation of [DeckRepository].
class DriftDeckRepository implements DeckRepository {
  DriftDeckRepository(this._db);

  final AppDatabase _db;

  @override
  Stream<List<Deck>> watchDecks(String notebookId) {
    final query = _db.select(_db.decks)
      ..where((t) => t.notebookId.equals(notebookId))
      ..orderBy([(t) => OrderingTerm.desc(t.updatedAt)]);

    return query.watch().asyncMap((rows) async {
      final counts = await _cardCounts(notebookId: notebookId);
      return rows.map((row) {
        final c = counts[row.id];
        return row.toDomain(
          cardCount: c?.total ?? 0,
          dueCount: c?.due ?? 0,
          newCount: c?.fresh ?? 0,
        );
      }).toList();
    });
  }

  @override
  Stream<Deck?> watchDeck(String deckId) {
    final query = _db.select(_db.decks)..where((t) => t.id.equals(deckId));
    return query.watchSingleOrNull().asyncMap((row) async {
      if (row == null) return null;
      final counts = await _cardCounts(deckId: deckId);
      final c = counts[deckId];
      return row.toDomain(
        cardCount: c?.total ?? 0,
        dueCount: c?.due ?? 0,
        newCount: c?.fresh ?? 0,
      );
    });
  }

  /// Total, due and never-seen card counts per deck, in one grouped query.
  ///
  /// "Due" is evaluated in SQL against the current time rather than in Dart,
  /// so a deck list with fifty decks stays one query rather than fifty.
  Future<Map<String, ({int total, int due, int fresh})>> _cardCounts({
    String? notebookId,
    String? deckId,
  }) async {
    final now = DateTime.now();

    final total = _db.flashcards.id.count();
    final due = _db.flashcards.id.count(
      filter: _db.flashcards.suspended.equals(false) &
          _db.flashcards.dueAt.isNotNull() &
          _db.flashcards.dueAt.isSmallerOrEqualValue(now),
    );
    // A new card is one that has never been reviewed.
    final fresh = _db.flashcards.id.count(
      filter: _db.flashcards.suspended.equals(false) &
          _db.flashcards.lastReviewedAt.isNull(),
    );

    final query = _db.selectOnly(_db.flashcards)
      ..addColumns([_db.flashcards.deckId, total, due, fresh])
      ..groupBy([_db.flashcards.deckId]);

    if (deckId != null) {
      query.where(_db.flashcards.deckId.equals(deckId));
    } else if (notebookId != null) {
      query.where(_db.flashcards.notebookId.equals(notebookId));
    }

    final rows = await query.get();
    return {
      for (final row in rows)
        row.read(_db.flashcards.deckId)!: (
          total: row.read(total) ?? 0,
          due: row.read(due) ?? 0,
          fresh: row.read(fresh) ?? 0,
        ),
    };
  }

  @override
  Future<void> createWithCards(Deck deck, List<Flashcard> cards) async {
    await _db.transaction(() async {
      await _db.into(_db.decks).insert(deck.toCompanion());
      await _db.batch((batch) {
        batch.insertAll(
          _db.flashcards,
          cards.map((c) => c.toCompanion()).toList(),
        );
      });
      // Bump the notebook so the library re-sorts by real activity.
      await (_db.update(_db.notebooks)
            ..where((t) => t.id.equals(deck.notebookId)))
          .write(NotebooksCompanion(updatedAt: Value(DateTime.now())));
    });
  }

  @override
  Future<void> deleteDeck(String deckId) async {
    // Cards cascade via the foreign key.
    await (_db.delete(_db.decks)..where((t) => t.id.equals(deckId))).go();
  }

  @override
  Future<void> renameDeck(String deckId, String title) async {
    await (_db.update(_db.decks)..where((t) => t.id.equals(deckId))).write(
      DecksCompanion(
        title: Value(title.trim()),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  @override
  Stream<List<Flashcard>> watchCards(String deckId) {
    final query = _db.select(_db.flashcards)
      ..where((t) => t.deckId.equals(deckId))
      ..orderBy([(t) => OrderingTerm.asc(t.createdAt)]);
    return query.watch().map((rows) => rows.map((r) => r.toDomain()).toList());
  }

  @override
  Future<List<Flashcard>> listCards(String deckId) async {
    final query = _db.select(_db.flashcards)
      ..where((t) => t.deckId.equals(deckId))
      ..orderBy([(t) => OrderingTerm.asc(t.createdAt)]);
    final rows = await query.get();
    return rows.map((r) => r.toDomain()).toList();
  }

  @override
  Future<void> saveCard(Flashcard card) async {
    await _db.into(_db.flashcards).insertOnConflictUpdate(card.toCompanion());
    await (_db.update(_db.decks)..where((t) => t.id.equals(card.deckId)))
        .write(DecksCompanion(updatedAt: Value(DateTime.now())));
  }

  @override
  Future<void> deleteCard(String cardId) async {
    await (_db.delete(_db.flashcards)..where((t) => t.id.equals(cardId))).go();
  }

  /// How many cards are due by the end of today, and when the next card after
  /// that falls due. Feeds the home-screen nudge and its reminder scheduling.
  @override
  Future<({int dueNow, DateTime? nextDue})> dueSummary() async {
    final now = DateTime.now();
    final endOfToday = DateTime(now.year, now.month, now.day, 23, 59, 59);

    // Never-reviewed cards are due immediately, which is why a null due date
    // counts toward "due now" rather than being skipped.
    final dueQuery = _db.select(_db.flashcards)
      ..where(
        (t) =>
            t.suspended.equals(false) &
            (t.dueAt.isNull() | t.dueAt.isSmallerOrEqualValue(endOfToday)),
      );
    final dueNow = (await dueQuery.get()).length;

    final nextQuery = _db.select(_db.flashcards)
      ..where(
        (t) =>
            t.suspended.equals(false) & t.dueAt.isBiggerThanValue(endOfToday),
      )
      ..orderBy([(t) => OrderingTerm.asc(t.dueAt)])
      ..limit(1);
    final next = await nextQuery.getSingleOrNull();

    return (dueNow: dueNow, nextDue: next?.dueAt);
  }

  @override
  Future<void> setSuspended(String cardId, {required bool suspended}) async {
    await (_db.update(_db.flashcards)..where((t) => t.id.equals(cardId)))
        .write(
      FlashcardsCompanion(
        suspended: Value(suspended),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }
}
