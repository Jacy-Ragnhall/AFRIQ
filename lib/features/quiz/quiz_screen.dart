import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/models/quiz_question.dart';
import '../../l10n/app_localizations.dart';
import '../common/afriq_surfaces.dart';
import 'quiz_result_screen.dart';
import 'quiz_session.dart';

/// Takes a quiz: one question at a time, answer, see why, continue.
class QuizScreen extends ConsumerWidget {
  const QuizScreen({super.key, required this.quizId, required this.quizTitle});

  final String quizId;
  final String quizTitle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(quizSessionProvider(quizId));
    final notifier = ref.read(quizSessionProvider(quizId).notifier);

    return Scaffold(
      appBar: AppBar(
        title: Text(quizTitle),
        bottom: state.loading || state.total == 0
            ? null
            : PreferredSize(
                preferredSize: const Size.fromHeight(3),
                child: LinearProgressIndicator(
                  value: state.progress,
                  minHeight: 3,
                ),
              ),
        actions: [
          if (!state.loading && !state.isFinished)
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Center(
                child: Text(
                  '${state.index + 1} / ${state.total}',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                ),
              ),
            ),
        ],
      ),
      body: AfriqCanvas(
        child: switch (state) {
        QuizSessionState(loading: true) =>
          const Center(child: CircularProgressIndicator()),
        QuizSessionState(total: 0) => const _NoQuestions(),
        QuizSessionState(isFinished: true) => QuizResultView(
            state: state,
            onRetry: notifier.restart,
          ),
        _ => _QuestionView(
            question: state.current!,
            selectedIndex: state.selectedIndex,
            onSelect: notifier.select,
            onNext: notifier.next,
            isLast: state.index == state.total - 1,
          ),
        },
      ),
    );
  }
}

/// The live question: type label, prompt, the answer options, and the single
/// advance button pinned to the bottom.
class _QuestionView extends StatelessWidget {
  const _QuestionView({
    required this.question,
    required this.selectedIndex,
    required this.onSelect,
    required this.onNext,
    required this.isLast,
  });

  final QuizQuestion question;
  final int? selectedIndex;
  final void Function(int) onSelect;
  final VoidCallback onNext;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);

    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  question.type.label,
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: theme.colorScheme.onSurfaceVariant,
                    letterSpacing: 0.4,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  question.prompt,
                  style: theme.textTheme.titleLarge?.copyWith(
                    height: 1.4,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 22),
                for (var i = 0; i < question.options.length; i++) ...[
                  _OptionTile(
                    label: question.options[i],
                    letter: String.fromCharCode(65 + i),
                    selected: selectedIndex == i,
                    onTap: () => onSelect(i),
                  ),
                  const SizedBox(height: 10),
                ],
              ],
            ),
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
            child: SizedBox(
              width: double.infinity,
              // One button: record the answer and move on. Disabled until an
              // option is chosen so a question cannot be skipped by accident.
              // The answer itself is not revealed until the results screen.
              child: FilledButton(
                onPressed: selectedIndex == null ? null : onNext,
                child: Text(
                    isLast ? l10n.quizFinishAndSeeResults : l10n.quizNextQuestion),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// One selectable answer, marked only as chosen or not — see the build note
/// on why right/wrong colouring is withheld until the results screen.
class _OptionTile extends StatelessWidget {
  const _OptionTile({
    required this.label,
    required this.letter,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final String letter;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    // No correct/wrong colouring during the quiz — only chosen or not.
    final border =
        selected ? theme.colorScheme.primary : theme.colorScheme.outlineVariant;
    final background =
        selected ? theme.colorScheme.primaryContainer : theme.colorScheme.surface;

    return Material(
      color: background,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            border: Border.all(color: border, width: selected ? 2 : 1),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                height: 26,
                width: 26,
                decoration: BoxDecoration(
                  color: selected
                      ? theme.colorScheme.primary
                      : theme.colorScheme.surfaceContainerHighest,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Text(
                  letter,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: selected
                        ? theme.colorScheme.onPrimary
                        : theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: theme.textTheme.bodyLarge?.copyWith(height: 1.35),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Empty state for a quiz that loaded but has no usable questions.
class _NoQuestions extends StatelessWidget {
  const _NoQuestions();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.help_outline_rounded,
              size: 48,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: 14),
            Text(l10n.quizNoUsableQuestions,
                style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(
              l10n.quizNoQuestionsMessage,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
