import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/theme/afriq_colors.dart';
import '../../domain/models/past_paper.dart';
import '../common/afriq_surfaces.dart';
import 'paper_editor_screen.dart';

/// Admin home for the past-paper bank: every paper, drafts included.
class AdminPapersScreen extends ConsumerWidget {
  const AdminPapersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(adminPapersProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Manage past papers')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _newPaper(context, ref),
        icon: const Icon(Icons.add_rounded),
        label: const Text('New paper'),
      ),
      body: AfriqCanvas(
        child: RefreshIndicator(
          onRefresh: () async => ref.invalidate(adminPapersProvider),
          child: switch (async) {
            AsyncData(:final value) when value.isEmpty => const _Empty(),
            AsyncData(:final value) => ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                itemCount: value.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (context, i) => _AdminPaperCard(
                  paper: value[i],
                  onTap: () => _openEditor(context, ref, value[i]),
                ),
              ),
            AsyncError(:final error) => _LoadError(message: '$error'),
            _ => const Center(child: CircularProgressIndicator()),
          },
        ),
      ),
    );
  }

  Future<void> _newPaper(BuildContext context, WidgetRef ref) async {
    final created = await showNewPaperSheet(context, ref);
    if (created != null && context.mounted) {
      ref.invalidate(adminPapersProvider);
      await _openEditorById(context, ref, created);
    }
  }

  Future<void> _openEditor(
    BuildContext context,
    WidgetRef ref,
    PastPaper paper,
  ) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PaperEditorScreen(paper: paper),
      ),
    );
    // Counts and publish state may have changed while editing.
    ref.invalidate(adminPapersProvider);
  }

  Future<void> _openEditorById(
    BuildContext context,
    WidgetRef ref,
    PastPaper paper,
  ) =>
      _openEditor(context, ref, paper);
}

class _AdminPaperCard extends StatelessWidget {
  const _AdminPaperCard({required this.paper, required this.onTap});

  final PastPaper paper;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: AfriqColors.softShadow,
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                AfriqIconTile(
                  icon: Icons.description_rounded,
                  tone: paper.published ? TileTone.gold : TileTone.purple,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              paper.subject,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w700,
                                color: AfriqColors.ink,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          _StatusBadge(published: paper.published),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${paper.subtitle} · ${paper.questionCount} '
                        '${paper.questionCount == 1 ? 'question' : 'questions'}',
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AfriqColors.inkMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: AfriqColors.inkMuted,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.published});

  final bool published;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: published ? AfriqColors.successSoft : AfriqColors.purpleSoft,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        published ? 'LIVE' : 'DRAFT',
        style: TextStyle(
          fontSize: 9,
          fontWeight: FontWeight.w900,
          letterSpacing: 0.6,
          color: published ? AfriqColors.successInk : AfriqColors.purple,
        ),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) {
    // A scroll view so pull-to-refresh works even when empty.
    return ListView(
      children: const [
        SizedBox(height: 120),
        Icon(Icons.post_add_rounded, size: 48, color: AfriqColors.inkMuted),
        SizedBox(height: 14),
        Center(
          child: Text(
            'No papers yet',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AfriqColors.ink,
            ),
          ),
        ),
        SizedBox(height: 6),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 40),
          child: Text(
            'Tap “New paper” to add one. It stays a draft — invisible to '
            'students — until you publish it.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              height: 1.45,
              color: AfriqColors.inkMuted,
            ),
          ),
        ),
      ],
    );
  }
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return ListView(
      children: [
        const SizedBox(height: 120),
        const Icon(Icons.cloud_off_rounded, size: 48, color: AfriqColors.inkMuted),
        const SizedBox(height: 14),
        const Center(
          child: Text(
            'Could not load papers',
            style: TextStyle(fontWeight: FontWeight.w700, color: AfriqColors.ink),
          ),
        ),
        const SizedBox(height: 6),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 40),
          child: Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 12, color: AfriqColors.inkMuted),
          ),
        ),
      ],
    );
  }
}
