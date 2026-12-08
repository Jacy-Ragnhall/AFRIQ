import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../core/theme/afriq_colors.dart';
import '../../domain/models/exam_type.dart';
import '../../domain/models/notebook.dart';
import '../../l10n/app_localizations.dart';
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
          Text(
            AppLocalizations.of(context).libraryTitle,
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.6,
              color: context.inkColor,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            AppLocalizations.of(context).notebookCount(count),
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w500,
              color: context.inkMutedColor,
            ),
          ),
        ],
      ),
    );
  }
}

/// Replaces the greeting while a search is active, so the count reflects
/// results rather than the whole library.
class _ResultCount extends StatelessWidget {
  const _ResultCount({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 8, 2, 6),
      child: Text(
        AppLocalizations.of(context).matchCount(count),
        style: TextStyle(
          fontSize: 13.5,
          fontWeight: FontWeight.w700,
          color: context.inkMutedColor,
        ),
      ),
    );
  }
}

/// Shown when a search matches nothing.
class _NoMatches extends StatelessWidget {
  const _NoMatches({required this.query});

  final String query;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.search_off_rounded,
              size: 48,
              color: context.inkMutedColor,
            ),
            const SizedBox(height: 14),
            Text(
              AppLocalizations.of(context).noNotebooksMatch,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: context.inkColor,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              AppLocalizations.of(context).nothingFoundFor(query.trim()),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                height: 1.45,
                color: context.inkMutedColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The home screen: every notebook the student owns.
class LibraryScreen extends ConsumerStatefulWidget {
  const LibraryScreen({super.key});

  @override
  ConsumerState<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends ConsumerState<LibraryScreen> {
  final _searchController = TextEditingController();
  // Whether the app bar shows the search field in place of the logo.
  bool _searching = false;
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _openSearch() => setState(() => _searching = true);

  void _closeSearch() {
    _searchController.clear();
    setState(() {
      _searching = false;
      _query = '';
    });
  }

  /// Matches a notebook against the query.
  ///
  /// Searches the title, the subject and the exam name, because a student
  /// thinks in any of the three — "biology", "GCE", or whatever they called
  /// the notebook.
  List<Notebook> _filter(List<Notebook> items) {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return items;
    return items.where((n) {
      return n.title.toLowerCase().contains(q) ||
          (n.subject?.toLowerCase().contains(q) ?? false) ||
          ExamTypeRegistry.labelFor(n.examType).toLowerCase().contains(q) ||
          ExamTypeRegistry.shortLabelFor(n.examType).toLowerCase().contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final notebooks = ref.watch(notebooksProvider);
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(
        title: _searching
            ? TextField(
                controller: _searchController,
                autofocus: true,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: l10n.searchNotebooks,
                  border: InputBorder.none,
                  filled: false,
                  contentPadding: EdgeInsets.zero,
                ),
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  color: context.inkColor,
                ),
                onChanged: (value) => setState(() => _query = value),
              )
            : const AfriqLogo(size: 30),
        actions: [
          IconButton(
            icon: Icon(_searching ? Icons.close_rounded : Icons.search_rounded),
            tooltip: _searching ? l10n.closeSearch : l10n.searchAction,
            onPressed: _searching ? _closeSearch : _openSearch,
          ),
          const SizedBox(width: 4),
        ],
      ),
      // The empty state carries its own call to action, so the FAB would be
      // a redundant second one. It is also hidden while searching, where it
      // would cover results.
      floatingActionButton: (notebooks.value?.isEmpty ?? true) || _searching
          ? null
          : FloatingActionButton.extended(
              onPressed: () => _createNotebook(context),
              icon: const Icon(Icons.add_rounded),
              label: Text(l10n.newNotebook),
            ),
      body: AfriqCanvas(
        child: notebooks.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => _LoadFailure(message: '$error'),
          data: (items) {
            if (items.isEmpty) {
              return EmptyState(
                icon: Icons.auto_stories_rounded,
                title: l10n.startFirstNotebook,
                message: l10n.firstNotebookMessage,
                actionLabel: l10n.newNotebook,
                onAction: () => _createNotebook(context),
              );
            }

            final visible = _filter(items);

            // Searched, but nothing matched — say so rather than showing a
            // blank screen that looks like the library emptied itself.
            if (visible.isEmpty) {
              return _NoMatches(query: _query);
            }

            return ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
              itemCount: visible.length + 1,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                // Row 0 is the header (greeting, or match count while
                // searching), baked into the list so it scrolls with cards.
                if (index == 0) {
                  return _searching && _query.trim().isNotEmpty
                      ? _ResultCount(count: visible.length)
                      : _LibraryGreeting(count: visible.length);
                }
                final notebook = visible[index - 1];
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

/// Shown when the notebook stream itself fails to load, with the raw error
/// underneath for support to act on.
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
              AppLocalizations.of(context).couldNotOpenLibrary,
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
