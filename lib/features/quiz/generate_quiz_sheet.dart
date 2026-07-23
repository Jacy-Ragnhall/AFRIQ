import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../domain/models/notebook.dart';
import '../../domain/services/ai_service.dart';
import '../common/offline_notice.dart';
import 'quiz_actions.dart';
import 'quiz_screen.dart';

/// Opens the generate-quiz flow.
Future<void> showGenerateQuizSheet(
  BuildContext context,
  Notebook notebook,
) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _GenerateQuizSheet(notebook: notebook),
  );
}

class _GenerateQuizSheet extends ConsumerStatefulWidget {
  const _GenerateQuizSheet({required this.notebook});

  final Notebook notebook;

  @override
  ConsumerState<_GenerateQuizSheet> createState() => _GenerateQuizSheetState();
}

class _GenerateQuizSheetState extends ConsumerState<_GenerateQuizSheet> {
  int _count = 10;
  bool _generating = false;
  String? _error;

  Future<void> _generate() async {
    setState(() {
      _generating = true;
      _error = null;
    });

    try {
      final quiz = await ref
          .read(quizActionsProvider)
          .generate(widget.notebook, count: _count);

      if (!mounted) return;
      Navigator.of(context).pop();
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => QuizScreen(quizId: quiz.id, quizTitle: quiz.title),
        ),
      );
    } on AiException catch (e) {
      if (!mounted) return;
      setState(() {
        _generating = false;
        _error = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _generating = false;
        _error = 'Something went wrong generating this quiz.';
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
            Text('Make a quiz', style: theme.textTheme.headlineSmall),
            const SizedBox(height: 4),
            Text(
              'Multiple choice, like the concours papers.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),

            if (!ai.isReal) ...[
              const SizedBox(height: 16),
              const OfflineNotice(
                message:
                    'This build has no AI key, so questions are built offline '
                    'by simple text rules. They are fill-in-the-blank only and '
                    'much weaker than AI-written questions.',
              ),
            ],

            const SizedBox(height: 24),
            Text('How many questions?', style: theme.textTheme.titleSmall),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              children: [
                for (final n in [5, 10, 20, 30])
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
                  color:
                      theme.colorScheme.errorContainer.withValues(alpha: 0.45),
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
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                          SizedBox(width: 12),
                          Text('Writing your questions…'),
                        ],
                      )
                    : Text('Generate $_count questions'),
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
