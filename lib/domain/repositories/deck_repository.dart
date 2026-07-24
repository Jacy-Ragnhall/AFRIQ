import '../models/deck.dart';
import '../models/flashcard.dart';

/// Storage-agnostic contract for decks and their cards.
abstract interface class DeckRepository {
  /// Live list of a notebook's decks, with due and new counts populated.
  Stream<List<Deck>> watchDecks(String notebookId);

  Stream<Deck?> watchDeck(String deckId);

  /// Inserts a deck and its cards in one transaction, so a deck can never
  /// exist with a partial set of cards after a crash mid-write.
  Future<void> createWithCards(Deck deck, List<Flashcard> cards);

  Future<void> deleteDeck(String deckId);

  Future<void> renameDeck(String deckId, String title);

  /// Live list of every card in a deck, including suspended ones.
  Stream<List<Flashcard>> watchCards(String deckId);

  Future<List<Flashcard>> listCards(String deckId);

  /// Persists a card's updated scheduling state after a review.
  Future<void> saveCard(Flashcard card);

  Future<void> deleteCard(String cardId);

  Future<void> setSuspended(String cardId, {required bool suspended});

  /// How many cards are due right now across every deck, and the earliest day
  /// a card comes up after today.
  ///
  /// Drives the study reminder, which is only scheduled for days that actually
  /// have work — a student who is caught up should not be nagged.
  Future<({int dueNow, DateTime? nextDue})> dueSummary();
}
