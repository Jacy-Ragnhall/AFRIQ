import 'package:flutter/material.dart';

import '../../core/theme/afriq_colors.dart';
import 'quiz_session.dart';

/// The score, and â€” more usefully â€” every question that was missed.
class QuizResultView extends StatelessWidget {
  const QuizResultView({
    super.key,
    required this.state,
    required this.onRetry,
  });

  final QuizSessionState state;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final mistakes = state.mistakes;
    final passed = state.scorePercent >= 50;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
      children: [
        Center(
          child: Column(
            children: [
              Container(
                height: 96,
                width: 96,
                decoration: BoxDecoration(
                  color: passed
                      ? const Color(0xFFDCF2E5)
                      : theme.colorScheme.errorContainer.withValues(alpha: 0.5),
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Text(
                  '${state.scorePercent}%',
                  style: theme.textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w900,
                    color: passed
                        ? AfriqColors.success
                        : theme.colorScheme.onErrorContainer,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                '${state.correctCount} of ${state.answers.length} correct',
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: 6),
              Text(
                mistakes.isEmpty
                    ? 'Every question right. Move on to harder material.'
                    : 'Go through what you missed â€” that is where the marks '
                        'are.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 28),

        if (mistakes.isNotEmpty) ...[
          Text(
            'What you missed',
            style: theme.textTheme.titleSmall,
          ),
          const SizedBox(height: 12),
          for (final answer in mistakes) ...[
            _MistakeCard(answer: answer),
            const SizedBox(height: 12),
          ],
          const SizedBox(height: 8),
        ],

        FilledButton(
          onPressed: onRetry,
          child: const Text('Try this quiz again'),
        ),
        const SizedBox(height: 8),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Done'),
        ),
      ],
    );
  }
}

class _MistakeCard extends StatelessWidget {
  const _MistakeCard({required this.answer});

  final AnsweredQuestion answer;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              answer.question.prompt,
              style: theme.textTheme.bodyLarge?.copyWith(
                fontWeight: FontWeight.w600,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 12),
            _AnswerRow(
              icon: Icons.close_rounded,
              color: theme.colorScheme.error,
              label: 'You said',
              value: answer.selectedAnswer,
            ),
            const SizedBox(height: 6),
            _AnswerRow(
              icon: Icons.check_rounded,
              color: AfriqColors.success,
              label: 'Correct',
              value: answer.question.correctAnswer,
            ),
            if (answer.question.explanation != null) ...[
              const SizedBox(height: 12),
              Text(
                answer.question.explanation!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  height: 1.45,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _AnswerRow extends StatelessWidget {
  const _AnswerRow({
    required this.icon,
    required this.color,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final Color color;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 8),
        Text(
          '$label: ',
          style: theme.textTheme.bodySmall?.copyWith(
            fontWeight: FontWeight.w700,
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: theme.textTheme.bodySmall?.copyWith(height: 1.35),
          ),
        ),
      ],
    );
  }
}
