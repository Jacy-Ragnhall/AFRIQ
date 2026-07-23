import 'package:flutter/foundation.dart';

/// A set of flashcards generated together from one notebook.
///
/// Decks are kept separate from notebooks so a student can generate more than
/// one — say a broad set early in the term and a tighter set on the topics
/// they keep failing — without the two merging into an unreviewable pile.
@immutable
class Deck {
  const Deck({
    required this.id,
    required this.notebookId,
    required this.title,
    required this.createdAt,
    required this.updatedAt,
    this.generatedBy,
    this.languageCode = 'en',
    this.cardCount = 0,
    this.dueCount = 0,
    this.newCount = 0,
  });

  final String id;
  final String notebookId;
  final String title;

  /// Which generator produced this deck, e.g. "Gemini" or "Offline
  /// generator". Shown in the UI so a student can tell whether a weak deck
  /// came from the offline fallback.
  final String? generatedBy;

  final String languageCode;

  /// Denormalised counts, computed per query rather than stored.
  final int cardCount;
  final int dueCount;
  final int newCount;

  final DateTime createdAt;
  final DateTime updatedAt;

  /// Cards waiting right now — due reviews plus never-seen cards.
  int get studyableCount => dueCount + newCount;

  bool get hasWork => studyableCount > 0;

  /// True when the deck was made without a real language model, which the UI
  /// flags so expectations match output.
  bool get isOfflineGenerated => generatedBy == 'Offline generator';

  Deck copyWith({
    String? title,
    int? cardCount,
    int? dueCount,
    int? newCount,
    DateTime? updatedAt,
  }) {
    return Deck(
      id: id,
      notebookId: notebookId,
      title: title ?? this.title,
      generatedBy: generatedBy,
      languageCode: languageCode,
      cardCount: cardCount ?? this.cardCount,
      dueCount: dueCount ?? this.dueCount,
      newCount: newCount ?? this.newCount,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Deck &&
          other.id == id &&
          other.title == title &&
          other.cardCount == cardCount &&
          other.dueCount == dueCount &&
          other.newCount == newCount;

  @override
  int get hashCode => Object.hash(id, title, cardCount, dueCount, newCount);
}
