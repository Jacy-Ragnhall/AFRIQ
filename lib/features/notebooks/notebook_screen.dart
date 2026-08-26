import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../l10n/app_localizations.dart';
import '../../app/providers.dart';
import '../../core/theme/afriq_colors.dart';
import '../../domain/models/notebook.dart';
import '../common/empty_state.dart';
import '../common/afriq_surfaces.dart';
import '../flashcards/deck_card.dart';
import '../flashcards/generate_deck_sheet.dart';
import '../flashcards/deck_actions.dart';
import '../audio/audio_actions.dart';
import '../audio/audio_card.dart';
import '../audio/audio_player_screen.dart';
import '../audio/generate_audio_sheet.dart';
import '../flashcards/study_screen.dart';
import '../quiz/generate_quiz_sheet.dart';
import '../quiz/quiz_actions.dart';
import '../quiz/quiz_card.dart';
import '../quiz/quiz_screen.dart';
import '../sources/add_source_sheet.dart';
import '../sources/source_actions.dart';
import '../sources/source_tile.dart';
import '../sources/source_text_screen.dart';
import '../tutor/tutor_screen.dart';
import 'notebook_actions.dart';

/// A single notebook: its sources, and the actions that consume them.
class NotebookScreen extends ConsumerWidget {
  const NotebookScreen({super.key, required this.notebookId});

  final String notebookId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final notebookAsync = ref.watch(notebookProvider(notebookId));
    final sourcesAsync = ref.watch(sourcesProvider(notebookId));

    final notebook = notebookAsync.value;

    return Scaffold(
      appBar: AppBar(
        title: Text(notebook?.title ?? l10n.nbNotebook),
        actions: [
          if (notebook != null)
            PopupMenuButton<String>(
              onSelected: (value) => _onMenu(context, ref, notebook, value),
              itemBuilder: (_) => [
                PopupMenuItem(value: 'rename', child: Text(l10n.nbRename)),
                PopupMenuItem(
                  value: 'delete',
                  child: Text(l10n.nbDeleteNotebook),
                ),
              ],
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showAddSourceSheet(context, ref, notebookId),
        icon: const Icon(Icons.add_rounded),
        label: Text(l10n.nbAddSource),
      ),
      body: AfriqCanvas(
        child: sourcesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(child: Text('$error')),
        data: (sources) {
          if (sources.isEmpty) {
            return EmptyState(
              icon: Icons.note_add_outlined,
              title: l10n.nbNoSourcesTitle,
              message: l10n.nbNoSourcesMessage,
              actionLabel: l10n.nbAddSource,
              onAction: () => showAddSourceSheet(context, ref, notebookId),
            );
          }

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
            children: [
              if (notebook != null) _StudyActions(notebook: notebook),
              if (notebook != null) _DeckSection(notebook: notebook),
              if (notebook != null) _QuizSection(notebook: notebook),
              if (notebook != null) _AudioSection(notebook: notebook),
              const SizedBox(height: 20),
              AfriqSectionHeader(title: l10n.nbSources, count: sources.length),
              const SizedBox(height: 10),
              for (final source in sources) ...[
                SourceTile(
                  source: source,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => SourceTextScreen(source: source),
                    ),
                  ),
                  onRetry: () =>
                      ref.read(sourceActionsProvider).retry(source),
                  onDelete: () =>
                      ref.read(sourceActionsProvider).delete(source.id),
                ),
                const SizedBox(height: 10),
              ],
            ],
          );
        },
        ),
      ),
    );
  }

  Future<void> _onMenu(
    BuildContext context,
    WidgetRef ref,
    Notebook notebook,
    String value,
  ) async {
    final l10n = AppLocalizations.of(context);
    switch (value) {
      case 'rename':
        final controller = TextEditingController(text: notebook.title);
        final newTitle = await showDialog<String>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: Text(l10n.nbRenameNotebook),
            content: TextField(controller: controller, autofocus: true),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: Text(l10n.cancel),
              ),
              FilledButton(
                onPressed: () =>
                    Navigator.of(dialogContext).pop(controller.text),
                child: Text(l10n.save),
              ),
            ],
          ),
        );
        if (newTitle != null && newTitle.trim().isNotEmpty) {
          await ref.read(notebookActionsProvider).rename(notebook, newTitle);
        }

      case 'delete':
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: Text(l10n.nbDeleteConfirmTitle),
            content: Text(
              l10n.nbDeleteConfirmMessage(
                notebook.title,
                notebook.sourceCount,
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: Text(l10n.cancel),
              ),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: Theme.of(context).colorScheme.error,
                ),
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: Text(l10n.delete),
              ),
            ],
          ),
        );
        if (confirmed ?? false) {
          await ref.read(notebookActionsProvider).delete(notebook.id);
          if (context.mounted) context.pop();
        }
    }
  }
}

/// The generate actions. Disabled until at least one source is readable,
/// with the reason stated rather than left to guesswork.
class _StudyActions extends StatelessWidget {
  const _StudyActions({required this.notebook});

  final Notebook notebook;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final enabled = notebook.canGenerate;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: _ActionCard(
                icon: Icons.style_rounded,
                label: l10n.nbFlashcards,
                enabled: enabled,
                onTap: () => showGenerateDeckSheet(context, notebook),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _ActionCard(
                icon: Icons.quiz_rounded,
                label: l10n.nbQuiz,
                enabled: enabled,
                onTap: () => showGenerateQuizSheet(context, notebook),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _ActionCard(
                icon: Icons.headphones_rounded,
                label: l10n.nbAudio,
                enabled: enabled,
                onTap: () => showGenerateAudioSheet(context, notebook),
              ),
            ),
          ],
        ),
        if (enabled) ...[
          const SizedBox(height: 10),
          _AskTutorButton(notebook: notebook),
        ],
        if (!enabled) ...[
          const SizedBox(height: 10),
          Text(
            notebook.isEmpty
                ? l10n.nbUnlockHint
                : l10n.nbWaitingHint,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
          ),
        ],
      ],
    );
  }
}

/// The AI tutor entry point: a distinct full-width button under the generate
/// row, because asking questions is a different action from generating study
/// material and deserves its own affordance.
class _AskTutorButton extends StatelessWidget {
  const _AskTutorButton({required this.notebook});

  final Notebook notebook;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Material(
      color: AfriqColors.purpleSoft,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => TutorScreen(notebook: notebook),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              const Icon(Icons.auto_awesome_rounded,
                  color: AfriqColors.purple, size: 22),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.nbAskTutor,
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: AfriqColors.purple,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      l10n.nbAskTutorSub,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: AfriqColors.purple.withValues(alpha: 0.8),
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded,
                  color: AfriqColors.purple),
            ],
          ),
        ),
      ),
    );
  }
}

/// The notebook's decks, shown only once at least one exists.
class _DeckSection extends ConsumerWidget {
  const _DeckSection({required this.notebook});

  final Notebook notebook;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final decks = ref.watch(decksProvider(notebook.id)).value ?? const [];
    if (decks.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 22),
        Text(l10n.nbFlashcardDecks,
            style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 10),
        for (final deck in decks) ...[
          DeckCard(
            deck: deck,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => StudyScreen(
                  deckId: deck.id,
                  deckTitle: deck.title,
                ),
              ),
            ),
            onDelete: () => ref.read(deckActionsProvider).delete(deck.id),
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}

/// The notebook's audio overviews, shown only once at least one exists.
class _AudioSection extends ConsumerWidget {
  const _AudioSection({required this.notebook});

  final Notebook notebook;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final overviews =
        ref.watch(audioOverviewsProvider(notebook.id)).value ?? const [];
    if (overviews.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 22),
        Text(l10n.nbAudioOverviews,
            style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 10),
        for (final overview in overviews) ...[
          AudioCard(
            overview: overview,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => AudioPlayerScreen(
                  overviewId: overview.id,
                  title: overview.title,
                ),
              ),
            ),
            onDelete: () =>
                ref.read(audioActionsProvider).delete(overview.id),
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}

/// The notebook's quizzes, shown only once at least one exists.
class _QuizSection extends ConsumerWidget {
  const _QuizSection({required this.notebook});

  final Notebook notebook;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final quizzes = ref.watch(quizzesProvider(notebook.id)).value ?? const [];
    if (quizzes.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 22),
        Text(l10n.nbQuizzes, style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 10),
        for (final quiz in quizzes) ...[
          QuizCard(
            quiz: quiz,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => QuizScreen(
                  quizId: quiz.id,
                  quizTitle: quiz.title,
                ),
              ),
            ),
            onDelete: () => ref.read(quizActionsProvider).delete(quiz.id),
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}

class _ActionCard extends StatelessWidget {
  const _ActionCard({
    required this.icon,
    required this.label,
    required this.enabled,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Opacity(
      opacity: enabled ? 1 : 0.45,
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: enabled ? onTap : null,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
            child: Column(
              children: [
                AfriqIconTile(icon: icon, size: 40),
                const SizedBox(height: 10),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
