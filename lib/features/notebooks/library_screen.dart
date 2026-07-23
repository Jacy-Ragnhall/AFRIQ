import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../core/theme/afriq_colors.dart';
import '../common/afriq_logo.dart';
import '../common/afriq_surfaces.dart';
import '../common/empty_state.dart';
import 'create_notebook_sheet.dart';
import 'notebook_card.dart';

/// Sits above the notebook list, giving the home screen a point of focus
/// instead of opening straight into rows of cards.
class _LibraryGreeting extends StatelessWidget {
  const _LibraryGreeting({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 8, 2, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Your library',
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.6,
              color: AfriqColors.ink,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            count == 1
                ? '1 notebook'
                : '$count notebooks',
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w500,
              color: AfriqColors.inkMuted,
            ),
          ),
        ],
      ),
    );
  }
}

/// The home screen: every notebook the student owns.
class LibraryScreen extends ConsumerWidget {
  const LibraryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notebooks = ref.watch(notebooksProvider);

    return Scaffold(
      appBar: AppBar(
        title: const AfriqLogo(size: 30),
        actions: [
          IconButton(
            icon: const Icon(Icons.search_rounded),
            tooltip: 'Search',
            onPressed: () {},
          ),
          const SizedBox(width: 4),
        ],
      ),
      // The empty state carries its own call to action, so the FAB would be
      // a redundant second one.
      floatingActionButton: (notebooks.value?.isEmpty ?? true)
          ? null
          : FloatingActionButton.extended(
              onPressed: () => _createNotebook(context),
              icon: const Icon(Icons.add_rounded),
              label: const Text('New notebook'),
            ),
      body: AfriqCanvas(
        child: notebooks.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => _LoadFailure(message: '$error'),
          data: (items) {
            if (items.isEmpty) {
              return EmptyState(
                icon: Icons.auto_stories_rounded,
                title: 'Start your first notebook',
                message:
                    'A notebook holds your notes, past papers and links for one '
                    'subject. AFRIQ turns them into flashcards, quizzes and '
                    'audio.',
                actionLabel: 'New notebook',
                onAction: () => _createNotebook(context),
              );
            }

            return ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
              itemCount: items.length + 1,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                if (index == 0) {
                  return _LibraryGreeting(count: items.length);
                }
                final notebook = items[index - 1];
                return NotebookCard(
                  notebook: notebook,
                  onTap: () => context.push('/notebook/${notebook.id}'),
                );
              },
            );
          },
        ),
      ),
    );
  }

  Future<void> _createNotebook(BuildContext context) async {
    final id = await showCreateNotebookSheet(context);
    if (id != null && context.mounted) {
      context.push('/notebook/$id');
    }
  }
}

class _LoadFailure extends StatelessWidget {
  const _LoadFailure({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.error_outline_rounded,
              size: 40,
              color: Theme.of(context).colorScheme.error,
            ),
            const SizedBox(height: 12),
            Text(
              'Could not open your library',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 6),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
