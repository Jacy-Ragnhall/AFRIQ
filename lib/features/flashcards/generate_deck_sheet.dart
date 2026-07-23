import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../domain/models/notebook.dart';
import '../../domain/services/ai_service.dart';
import '../common/offline_notice.dart';
import 'deck_actions.dart';
import 'study_screen.dart';

/// Opens the generate-flashcards flow. Returns once the deck exists, or the
/// student cancels, or generation fails with a message shown.
Future<void> showGenerateDeckSheet(
  BuildContext context,
  Notebook notebook,
) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    // Generation can take a while; dismissing mid-flight would strand it.
    isDismissible: true,
    builder: (_) => _GenerateDeckSheet(notebook: notebook),
  );
}

class _GenerateDeckSheet extends ConsumerStatefulWidget {
  const _GenerateDeckSheet({required this.notebook});

  final Notebook notebook;

  @override
  ConsumerState<_GenerateDeckSheet> createState() => _GenerateDeckSheetState();
}

class _GenerateDeckSheetState extends ConsumerState<_GenerateDeckSheet> {
  int _count = 20;
  bool _generating = false;
  String? _error;

  Future<void> _generate() async {
    setState(() {
      _generating = true;
      _error = null;
    });

    try {
      final deck = await ref
          .read(deckActionsProvider)
          .generate(widget.notebook, count: _count);

      if (!mounted) return;
      Navigator.of(context).pop();
      // Straight into studying: a deck the student never opens is wasted work.
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => StudyScreen(deckId: deck.id, deckTitle: deck.title),
        ),
      );
    } on AiException catch (e) {
      if (!mounted) return;
      setState(() {
        _generating = false;
        _error = e.message;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _generating = false;
        _error = 'Something went wrong generating this deck.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ai = ref.watch(aiServiceProvider);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Make flashcards', style: theme.textTheme.headlineSmall),
            const SizedBox(height: 4),
            Text(
              'Generated from every readable source in this notebook.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),

            if (!ai.isReal) ...[
              const SizedBox(height: 16),
              const OfflineNotice(
                message:
                    'This build has no AI key, so cards are made offline by '
                    'simple text rules. They work, but they are much weaker '
                    'than AI-written cards.',
              ),
            ],

            const SizedBox(height: 24),
            Text('How many cards?', style: theme.textTheme.titleSmall),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              children: [
                for (final n in [10, 20, 30, 50])
                  ChoiceChip(
                    label: Text('$n'),
                    selected: _count == n,
                    onSelected:
                        _generating ? null : (_) => setState(() => _count = n),
                  ),
              ],
            ),

            if (_error != null) ...[
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: theme.colorScheme.errorContainer
                      .withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  _error!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onErrorContainer,
                    height: 1.4,
                  ),
                ),
              ),
            ],

            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _generating ? null : _generate,
                child: _generating
                    ? const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          SizedBox(
                            height: 18,
                            width: 18,
                            child:
                                CircularProgressIndicator(strokeWidth: 2),
                          ),
                          SizedBox(width: 12),
                          Text('Writing your cards…'),
                        ],
                      )
                    : Text('Generate $_count cards'),
              ),
            ),
            if (_generating) ...[
              const SizedBox(height: 10),
              Text(
                'This can take up to a minute. Keep the app open.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

