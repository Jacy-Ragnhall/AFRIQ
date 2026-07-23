import 'package:flutter/material.dart';

import '../../core/theme/afriq_colors.dart';
import '../../domain/models/quiz.dart';

/// One quiz in a notebook's quiz list.
class QuizCard extends StatelessWidget {
  const QuizCard({
    super.key,
    required this.quiz,
    required this.onTap,
    required this.onDelete,
  });

  final Quiz quiz;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                height: 42,
                width: 42,
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.quiz_rounded,
                  size: 21,
                  color: theme.colorScheme.onPrimaryContainer,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      quiz.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      _subtitle(),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              if (quiz.bestScorePercent != null) _ScoreBadge(quiz: quiz),
              IconButton(
                icon: const Icon(Icons.more_vert_rounded, size: 20),
                tooltip: 'Options',
                onPressed: () => _showOptions(context),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _subtitle() {
    final parts = <String>[
      '${quiz.questionCount} '
          '${quiz.questionCount == 1 ? 'question' : 'questions'}',
    ];

    if (quiz.hasBeenAttempted) {
      parts.add(
        '${quiz.attemptCount} '
        '${quiz.attemptCount == 1 ? 'attempt' : 'attempts'}',
      );
    } else {
      parts.add('not tried yet');
    }

    if (quiz.isOfflineGenerated) parts.add('offline');

    return parts.join(' Â· ');
  }

  void _showOptions(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.delete_outline_rounded),
              title: const Text('Delete quiz'),
              subtitle: const Text('Removes its questions and your scores'),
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

/// Best score so far. Green once past the 50% mark most papers treat as a pass.
class _ScoreBadge extends StatelessWidget {
  const _ScoreBadge({required this.quiz});

  final Quiz quiz;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final best = quiz.bestScorePercent!;
    final passed = best >= 50;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: passed
            ? const Color(0xFFDCF2E5)
            : theme.colorScheme.errorContainer.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        '$best%',
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w800,
          color: passed
              ? AfriqColors.success
              : theme.colorScheme.onErrorContainer,
        ),
      ),
    );
  }
}
