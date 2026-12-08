import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/theme/afriq_colors.dart';
import '../../domain/models/quiz_question.dart';
import '../common/study_pattern_background.dart';

/// Progress-screen entry to the mistakes loop. Hidden when there is nothing to
/// review, so it appears only once the student has actually missed something.
class WeakSpotsCard extends ConsumerWidget {
  const WeakSpotsCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final weak = ref.watch(weakQuestionsProvider).value ?? const [];
    if (weak.isEmpty) return const SizedBox.shrink();
    final n = weak.length;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Material(
        color: AfriqColors.goldSoft,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const WeakReviewScreen()),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  height: 44,
                  width: 44,
                  decoration: BoxDecoration(
                    color: AfriqColors.goldLight.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.crisis_alert_rounded,
                      color: AfriqColors.goldInk, size: 24),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Review your weak spots',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: AfriqColors.goldInk,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        n == 1
                            ? '1 question you keep missing'
                            : '$n questions you keep missing',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: AfriqColors.goldInk.withValues(alpha: 0.85),
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded,
                    color: AfriqColors.goldInk),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Re-tests the student on questions they have missed, weakest first.
///
/// Reveal-per-question, like flashcard-style practice: answer, see whether it
/// was right and why, move on. Each answer is folded back into the question's
/// tally, so a question mastered here drops out of the weak set next time —
/// the mistakes loop that makes practice compound.
class WeakReviewScreen extends ConsumerStatefulWidget {
  const WeakReviewScreen({super.key});

  @override
  ConsumerState<WeakReviewScreen> createState() => _WeakReviewScreenState();
}

class _WeakReviewScreenState extends ConsumerState<WeakReviewScreen> {
  List<QuizQuestion> _questions = const [];
  int _index = 0;
  int? _selected;
  bool _revealed = false;

  /// questionId -> was it answered correctly this round.
  final Map<String, bool> _results = {};
  bool _finished = false;
  bool _recorded = false;

  QuizQuestion get _question => _questions[_index];

  /// Locks in the chosen answer and scores it against the correct index.
  /// Idempotent: a second call after the reveal, or with nothing selected,
  /// is a no-op.
  void _reveal() {
    if (_revealed || _selected == null) return;
    setState(() {
      _revealed = true;
      _results[_question.id] = _selected == _question.correctIndex;
    });
  }

  /// Moves to the next question, or ends the round on the last one.
  void _next() {
    if (_index >= _questions.length - 1) {
      _finish();
      return;
    }
    setState(() {
      _index++;
      _selected = null;
      _revealed = false;
    });
  }

  /// Folds this round's results back into the store exactly once, then flips
  /// to the summary. Guarded by [_recorded] so a rebuild can't double-count.
  Future<void> _finish() async {
    if (!_recorded) {
      _recorded = true;
      await ref.read(quizRepositoryProvider).recordReview(_results);
      // Recompute the weak set and the progress rollups that depend on it.
      ref.invalidate(weakQuestionsProvider);
    }
    if (mounted) setState(() => _finished = true);
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(weakQuestionsProvider);
    final loaded = async.value ?? const <QuizQuestion>[];
    // Snapshot the weak set once, on first arrival, then work from our own
    // copy. Finishing a round records results and invalidates the provider,
    // which shrinks the weak set — we must not let that reshuffle the list
    // out from under a session the student is still working through.
    if (_questions.isEmpty && loaded.isNotEmpty) {
      _questions = loaded;
    }

    if (_questions.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Review mistakes')),
        body: Center(
          child: switch (async) {
            AsyncLoading() => const CircularProgressIndicator(),
            _ => Padding(
                padding: const EdgeInsets.all(32),
                child: Text(
                  'No weak questions right now. Take a few quizzes and any you '
                  'miss will show up here to review.',
                  textAlign: TextAlign.center,
                  style: TextStyle(height: 1.45, color: context.inkMutedColor),
                ),
              ),
          },
        ),
      );
    }

    if (_finished) {
      final correct = _results.values.where((v) => v).length;
      return _ReviewSummary(correct: correct, total: _results.length);
    }

    final isLast = _index == _questions.length - 1;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Review mistakes'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(3),
          child: LinearProgressIndicator(
            value: (_index + 1) / _questions.length,
            minHeight: 3,
          ),
        ),
      ),
      body: StudyPatternBackground(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
                children: [
                  Text(
                    '${_index + 1} of ${_questions.length}',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: context.inkMutedColor,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _question.prompt,
                    style: TextStyle(
                      fontSize: 19,
                      height: 1.4,
                      fontWeight: FontWeight.w700,
                      color: context.inkColor,
                    ),
                  ),
                  const SizedBox(height: 20),
                  for (var i = 0; i < _question.options.length; i++) ...[
                    _Option(
                      letter: String.fromCharCode(65 + i),
                      label: _question.options[i],
                      state: _stateFor(i),
                      onTap: _revealed
                          ? null
                          : () => setState(() => _selected = i),
                    ),
                    const SizedBox(height: 10),
                  ],
                  if (_revealed && _question.explanation != null) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AfriqColors.goldSoft,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(
                        _question.explanation!,
                        style: const TextStyle(
                          fontSize: 14,
                          height: 1.45,
                          color: AfriqColors.goldInk,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 14),
                child: SizedBox(
                  width: double.infinity,
                  child: _revealed
                      ? FilledButton(
                          onPressed: _next,
                          child: Text(isLast ? 'See result' : 'Next question'),
                        )
                      : FilledButton(
                          onPressed: _selected == null ? null : _reveal,
                          child: const Text('Check answer'),
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// The visual state for option [i]. Before the reveal only the chosen option
  /// stands out; after it, the correct answer and any wrong pick are marked.
  _OptionState _stateFor(int i) {
    if (!_revealed) {
      return _selected == i ? _OptionState.selected : _OptionState.idle;
    }
    if (i == _question.correctIndex) return _OptionState.correct;
    if (i == _selected) return _OptionState.wrong;
    return _OptionState.idle;
  }
}

/// Visual state of an answer option, driving its border, fill, and badge.
enum _OptionState { idle, selected, correct, wrong }

/// A single tappable answer row, coloured by its [_OptionState].
class _Option extends StatelessWidget {
  const _Option({
    required this.letter,
    required this.label,
    required this.state,
    required this.onTap,
  });

  final String letter;
  final String label;
  final _OptionState state;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final (Color border, Color background, Color badge) = switch (state) {
      _OptionState.idle => (AfriqColors.hairline, Colors.white, const Color(0xFFF1EFF6)),
      _OptionState.selected =>
        (AfriqColors.purple, AfriqColors.purpleSoft, AfriqColors.purple),
      _OptionState.correct =>
        (AfriqColors.success, AfriqColors.successSoft, AfriqColors.success),
      _OptionState.wrong =>
        (AfriqColors.danger, const Color(0xFFFDECEA), AfriqColors.danger),
    };

    return AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: border,
          width: state == _OptionState.idle ? 1 : 2,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  height: 26,
                  width: 26,
                  decoration: BoxDecoration(color: badge, shape: BoxShape.circle),
                  alignment: Alignment.center,
                  child: switch (state) {
                    _OptionState.correct => const Icon(Icons.check_rounded,
                        size: 16, color: Colors.white),
                    _OptionState.wrong => const Icon(Icons.close_rounded,
                        size: 16, color: Colors.white),
                    _ => Text(
                        letter,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: state == _OptionState.selected
                              ? Colors.white
                              : context.inkMutedColor,
                        ),
                      ),
                  },
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 15,
                      height: 1.35,
                      color: context.inkColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// End-of-round score screen, with a reminder that the ones answered right
/// this time will drop out of the weak set.
class _ReviewSummary extends StatelessWidget {
  const _ReviewSummary({required this.correct, required this.total});

  final int correct;
  final int total;

  @override
  Widget build(BuildContext context) {
    final percent = total == 0 ? 0 : ((correct / total) * 100).round();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Review done'),
        automaticallyImplyLeading: false,
      ),
      body: StudyPatternBackground(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  height: 96,
                  width: 96,
                  decoration: const BoxDecoration(
                    gradient: AfriqColors.goldSweep,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    '$percent%',
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'You nailed $correct of $total',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: context.inkColor,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'The ones you got right this time will move out of your weak '
                  'set. Come back to clear the rest.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13.5,
                    height: 1.45,
                    color: context.inkMutedColor,
                  ),
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Done'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
