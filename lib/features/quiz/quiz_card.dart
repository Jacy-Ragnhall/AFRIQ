import 'package:flutter/material.dart';

import '../../core/theme/afriq_colors.dart';
import '../../domain/models/quiz.dart';
import '../../l10n/app_localizations.dart';
import '../common/afriq_surfaces.dart';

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
    final l10n = AppLocalizations.of(context);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              const AfriqIconTile(icon: Icons.quiz_rounded),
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
                      _subtitle(context),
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
                tooltip: l10n.quizgOptions,
                onPressed: () => _showOptions(context),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// The dotted one-liner under the title: question count, then whether it has
  /// been attempted, then an "offline" tag for quizzes generated without AI.
  String _subtitle(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final parts = <String>[
      l10n.quizgQuestionCount(quiz.questionCount),
    ];

    if (quiz.hasBeenAttempted) {
      parts.add(l10n.quizgAttemptCount(quiz.attemptCount));
    } else {
      parts.add(l10n.quizgNotTried);
    }

    if (quiz.isOfflineGenerated) parts.add(l10n.quizgOffline);

    return parts.join(' Â· ');
  }

  /// The overflow (three-dot) menu. Just delete, for now.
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
              title: Text(l10n.quizgDeleteQuiz),
              subtitle: Text(l10n.quizgDeleteSubtitle),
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
