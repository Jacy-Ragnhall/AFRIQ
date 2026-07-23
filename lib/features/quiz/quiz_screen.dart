import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/afriq_colors.dart';
import '../../domain/models/quiz_question.dart';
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
            checked: state.checked,
            onSelect: notifier.select,
            onCheck: notifier.check,
            onNext: notifier.next,
            isLast: state.index == state.total - 1,
          ),
        },
      ),
    );
  }
}

class _QuestionView extends StatelessWidget {
  const _QuestionView({
    required this.question,
    required this.selectedIndex,
    required this.checked,
    required this.onSelect,
    required this.onCheck,
    required this.onNext,
    required this.isLast,
  });

  final QuizQuestion question;
  final int? selectedIndex;
  final bool checked;
  final void Function(int) onSelect;
  final VoidCallback onCheck;
  final VoidCallback onNext;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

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
                    state: _stateFor(i),
                    onTap: checked ? null : () => onSelect(i),
                  ),
                  const SizedBox(height: 10),
                ],
                if (checked && question.explanation != null) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surfaceContainerHigh,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Why',
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          question.explanation!,
                          style: theme.textTheme.bodyMedium
                              ?.copyWith(height: 1.45),
                        ),
                      ],
                    ),
                  ),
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
              child: checked
                  ? FilledButton(
                      onPressed: onNext,
                      child: Text(isLast ? 'See results' : 'Next question'),
                    )
                  : FilledButton(
                      // Disabled until something is chosen, so a student
                      // cannot skip past a question by accident.
                      onPressed: selectedIndex == null ? null : onCheck,
                      child: const Text('Check answer'),
                    ),
            ),
          ),
        ),
      ],
    );
  }

  _OptionState _stateFor(int index) {
    if (!checked) {
      return selectedIndex == index
          ? _OptionState.selected
          : _OptionState.idle;
    }
    if (index == question.correctIndex) return _OptionState.correct;
    if (index == selectedIndex) return _OptionState.wrong;
    return _OptionState.idle;
  }
}

enum _OptionState { idle, selected, correct, wrong }

class _OptionTile extends StatelessWidget {
  const _OptionTile({
    required this.label,
    required this.letter,
    required this.state,
    required this.onTap,
  });

  final String label;
  final String letter;
  final _OptionState state;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final (Color border, Color background, Color? badge) = switch (state) {
      _OptionState.idle => (
          theme.colorScheme.outlineVariant,
          theme.colorScheme.surface,
          null,
        ),
      _OptionState.selected => (
          theme.colorScheme.primary,
          theme.colorScheme.primaryContainer,
          theme.colorScheme.primary,
        ),
      _OptionState.correct => (
          AfriqColors.success,
          const Color(0xFFDCF2E5),
          AfriqColors.success,
        ),
      _OptionState.wrong => (
          theme.colorScheme.error,
          theme.colorScheme.errorContainer.withValues(alpha: 0.5),
          theme.colorScheme.error,
        ),
    };

    return Material(
      color: background,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            border: Border.all(
              color: border,
              width: state == _OptionState.idle ? 1 : 2,
            ),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                height: 26,
                width: 26,
                decoration: BoxDecoration(
                  color: badge ?? theme.colorScheme.surfaceContainerHighest,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: switch (state) {
                  _OptionState.correct => const Icon(
                      Icons.check_rounded,
                      size: 17,
                      color: Colors.white,
                    ),
                  _OptionState.wrong => const Icon(
                      Icons.close_rounded,
                      size: 17,
                      color: Colors.white,
                    ),
                  _ => Text(
                      letter,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: state == _OptionState.selected
                            ? theme.colorScheme.onPrimary
                            : theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                },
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

class _NoQuestions extends StatelessWidget {
  const _NoQuestions();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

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
            Text('No usable questions', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(
              'The questions in this quiz could not be read. Generate it '
              'again.',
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
