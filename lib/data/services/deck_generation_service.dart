import 'package:uuid/uuid.dart';

import '../../domain/models/deck.dart';
import '../../domain/models/exam_type.dart';
import '../../domain/models/flashcard.dart';
import '../../domain/models/notebook.dart';
import '../../domain/repositories/deck_repository.dart';
import '../../domain/repositories/source_repository.dart';
import '../../domain/services/ai_service.dart';

/// Builds a deck from a notebook's sources.
///
/// Sits between the AI seam and storage so neither knows about the other: the
/// generator returns plain cards, this turns them into scheduled [Flashcard]s
/// and persists them as one deck.
class DeckGenerationService {
  const DeckGenerationService({
    required this.sources,
    required this.decks,
    required this.ai,
    this.uuid = const Uuid(),
  });

  final SourceRepository sources;
  final DeckRepository decks;
  final AiService ai;
  final Uuid uuid;

  /// Below this there is not enough material for a generator to work with,
  /// and asking anyway wastes a paid API call to produce nonsense.
  static const int minSourceChars = 400;

  Future<Deck> generate({
    required Notebook notebook,
    int count = 20,
    String? title,
  }) async {
    final text = await sources.readNotebookText(notebook.id);

    if (text.trim().length < minSourceChars) {
      throw const AiException(
        'There is not enough readable text in this notebook yet. Add more '
        'sources, or wait for the ones you added to finish.',
      );
    }

    final generated = await ai.generateFlashcards(
      sourceText: text,
      count: count,
      subject: notebook.subject,
      examLabel: ExamTypeRegistry.labelFor(notebook.examType),
      languageCode: notebook.languageCode,
    );

    final usable = generated.where((c) => c.isUsable).toList();
    if (usable.isEmpty) {
      throw const AiException(
        'No usable flashcards came back. Try again, or add clearer sources.',
      );
    }

    final now = DateTime.now();
    final deckId = uuid.v4();

    final deck = Deck(
      id: deckId,
      notebookId: notebook.id,
      title: title?.trim().isNotEmpty ?? false
          ? title!.trim()
          : _defaultTitle(notebook, now),
      generatedBy: ai.displayName,
      languageCode: notebook.languageCode,
      createdAt: now,
      updatedAt: now,
    );

    final cards = usable
        .map(
          (c) => Flashcard(
            id: uuid.v4(),
            deckId: deckId,
            notebookId: notebook.id,
            question: c.question,
            answer: c.answer,
            hint: c.hint,
            sourceTitle: c.sourceTitle,
            // dueAt stays null: a brand new card is due immediately.
            createdAt: now,
            updatedAt: now,
          ),
        )
        .toList();

    await decks.createWithCards(deck, cards);
    return deck;
  }

  String _defaultTitle(Notebook notebook, DateTime now) {
    final subject = notebook.subject ?? notebook.title;
    return '$subject — ${now.day}/${now.month}';
  }
}
