import 'package:flutter/material.dart';

import '../../core/theme/afriq_colors.dart';
import '../../l10n/app_localizations.dart';
import 'quiz_session.dart';

/// The score, and — more usefully — every question that was missed.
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
    final l10n = AppLocalizations.of(context);
    // 50% is the pass mark most GCE papers use; it drives the green/red split.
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
                l10n.quizScoreSummary(
                    state.correctCount, state.answers.length),
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: 6),
              Text(
                l10n.quizResultIntro,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 28),

        // The whole paper, in order, each question marked and explained. This
        // is the only place answers are shown — deliberately, so the quiz
        // itself stays like a real exam.
        Text(l10n.quizEveryQuestion, style: theme.textTheme.titleSmall),
        const SizedBox(height: 12),
        for (var i = 0; i < state.answers.length; i++) ...[
          _ReviewCard(number: i + 1, answer: state.answers[i]),
          const SizedBox(height: 12),
        ],
        const SizedBox(height: 8),

        FilledButton(
          onPressed: onRetry,
          child: Text(l10n.quizTryAgain),
        ),
        const SizedBox(height: 8),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.quizDone),
        ),
      ],
    );
  }
}

/// One question on the results screen: the prompt, every option marked, and
/// the explanation.
class _ReviewCard extends StatelessWidget {
  const _ReviewCard({required this.number, required this.answer});

  final int number;
  final AnsweredQuestion answer;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final q = answer.question;
    final correct = answer.isCorrect;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AfriqColors.purpleSoft,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    l10n.quizQuestionBadge(number),
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                      color: AfriqColors.purple,
                    ),
                  ),
                ),
                const Spacer(),
                Icon(
                  correct ? Icons.check_circle_rounded : Icons.cancel_rounded,
                  size: 18,
                  color: correct ? AfriqColors.success : theme.colorScheme.error,
                ),
                const SizedBox(width: 4),
                Text(
                  correct ? l10n.quizCorrect : l10n.quizWrong,
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color:
                        correct ? AfriqColors.success : theme.colorScheme.error,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              q.prompt,
              style: theme.textTheme.bodyLarge?.copyWith(
                fontWeight: FontWeight.w600,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 12),
            for (var i = 0; i < q.options.length; i++)
              _OptionResult(
                text: q.options[i],
                isCorrect: i == q.correctIndex,
                isChosen: i == answer.selectedIndex,
              ),
            if (q.explanation != null) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  q.explanation!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    height: 1.45,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// A single option on the results screen, marked as the correct answer, the
/// student's (wrong) pick, or neither.
class _OptionResult extends StatelessWidget {
  const _OptionResult({
    required this.text,
    required this.isCorrect,
    required this.isChosen,
  });

  final String text;
  final bool isCorrect;
  final bool isChosen;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);

    final (IconData icon, Color color, FontWeight weight) = isCorrect
        ? (Icons.check_circle_rounded, AfriqColors.success, FontWeight.w700)
        : isChosen
            ? (Icons.cancel_rounded, theme.colorScheme.error, FontWeight.w600)
            : (Icons.circle_outlined, theme.colorScheme.onSurfaceVariant,
                FontWeight.w400);

    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: theme.textTheme.bodyMedium?.copyWith(
                height: 1.3,
                fontWeight: weight,
                color: isCorrect
                    ? AfriqColors.successInk
                    : isChosen
                        ? theme.colorScheme.error
                        : theme.colorScheme.onSurface,
              ),
            ),
          ),
          if (isChosen && !isCorrect)
            Text(
              l10n.quizYourAnswer,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
                fontStyle: FontStyle.italic,
              ),
            ),
        ],
      ),
    );
  }
}

