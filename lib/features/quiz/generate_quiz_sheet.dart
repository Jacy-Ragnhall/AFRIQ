import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/theme/afriq_colors.dart';
import '../../domain/models/notebook.dart';
import '../../domain/models/quiz_difficulty.dart';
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
  QuizDifficulty _difficulty = QuizDifficulty.medium;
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
          .generate(widget.notebook, count: _count, difficulty: _difficulty);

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

            // Difficulty steers the AI. The offline generator ignores it, so
            // it is only offered when a real model is in use.
            if (ai.isReal) ...[
              const SizedBox(height: 20),
              Text('How hard?', style: theme.textTheme.titleSmall),
              const SizedBox(height: 10),
              Column(
                children: [
                  for (final level in QuizDifficulty.values)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: _DifficultyOption(
                        level: level,
                        selected: _difficulty == level,
                        onTap: _generating
                            ? null
                            : () => setState(() => _difficulty = level),
                      ),
                    ),
                ],
              ),
            ],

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

/// One selectable difficulty row: label, its one-line blurb, and a tick.
class _DifficultyOption extends StatelessWidget {
  const _DifficultyOption({
    required this.level,
    required this.selected,
    required this.onTap,
  });

  final QuizDifficulty level;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AfriqColors.purpleSoft : Colors.transparent,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? AfriqColors.purple : AfriqColors.hairline,
              width: selected ? 2 : 1,
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      level.label,
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: selected ? AfriqColors.purple : AfriqColors.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      level.blurb,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AfriqColors.inkMuted,
                      ),
                    ),
                  ],
                ),
              ),
              if (selected)
                const Icon(
                  Icons.check_circle_rounded,
                  size: 20,
                  color: AfriqColors.purple,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
