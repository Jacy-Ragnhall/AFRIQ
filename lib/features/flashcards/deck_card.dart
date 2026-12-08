import 'package:flutter/material.dart';

import '../../domain/models/deck.dart';
import '../../l10n/app_localizations.dart';
import '../common/afriq_surfaces.dart';

/// One deck in a notebook's deck list.
class DeckCard extends StatelessWidget {
  const DeckCard({
    super.key,
    required this.deck,
    required this.onTap,
    required this.onDelete,
  });

  final Deck deck;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              // Gold when there is work waiting, so a deck with due cards
              // stands out from one that is caught up.
              AfriqIconTile(
                icon: Icons.style_rounded,
                tone: deck.hasWork ? TileTone.gold : TileTone.purple,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      deck.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      _subtitle(l10n),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              if (deck.hasWork)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '${deck.studyableCount}',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: theme.colorScheme.onPrimary,
                    ),
                  ),
                ),
              IconButton(
                icon: const Icon(Icons.more_vert_rounded, size: 20),
                tooltip: l10n.deckOptions,
                onPressed: () => _showOptions(context),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// The dot-separated status line: card total first, then due and new counts,
  /// "all caught up" when there is nothing to study, and an offline tag for
  /// locally generated decks.
  String _subtitle(AppLocalizations l10n) {
    final parts = <String>[
      l10n.deckCards(deck.cardCount),
    ];

    if (deck.dueCount > 0) parts.add(l10n.deckDueCount(deck.dueCount));
    if (deck.newCount > 0) parts.add(l10n.deckNewCount(deck.newCount));
    if (!deck.hasWork) parts.add(l10n.deckAllCaughtUp);

    // Naming the offline generator keeps expectations honest about quality.
    if (deck.isOfflineGenerated) parts.add(l10n.deckOffline);

    return parts.join(' Â· ');
  }

  /// The overflow-menu sheet. Delete is the only action for now.
  void _showOptions(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.delete_outline_rounded),
              title: Text(l10n.deckDeleteDeck),
              subtitle: Text(l10n.deckDeleteDeckSubtitle),
              onTap: () {
                Navigator.of(sheetContext).pop();
                onDelete();
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}
