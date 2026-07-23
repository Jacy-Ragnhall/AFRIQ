import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../domain/models/deck.dart';
import '../../domain/models/notebook.dart';

/// Write-side operations for decks.
class DeckActions {
  const DeckActions(this._ref);

  final Ref _ref;

  /// Generates a deck. Throws [AiException] with a student-readable message
  /// on failure; callers surface it rather than swallowing it.
  Future<Deck> generate(Notebook notebook, {int count = 20}) {
    return _ref
        .read(deckGenerationServiceProvider)
        .generate(notebook: notebook, count: count);
  }

  Future<void> delete(String deckId) =>
      _ref.read(deckRepositoryProvider).deleteDeck(deckId);

  Future<void> rename(String deckId, String title) =>
      _ref.read(deckRepositoryProvider).renameDeck(deckId, title);

  Future<void> deleteCard(String cardId) =>
      _ref.read(deckRepositoryProvider).deleteCard(cardId);

  Future<void> setSuspended(String cardId, {required bool suspended}) => _ref
      .read(deckRepositoryProvider)
      .setSuspended(cardId, suspended: suspended);
}

final deckActionsProvider = Provider<DeckActions>((ref) => DeckActions(ref));
