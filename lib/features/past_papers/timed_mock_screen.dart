import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/theme/afriq_colors.dart';
import '../../domain/models/past_paper.dart';
import '../common/study_pattern_background.dart';

/// A timed sitting of a past paper's questions.
///
/// Unlike [PaperPracticeScreen], answers are hidden until the whole paper is
/// submitted — like a real exam — and a countdown runs the whole time,
/// auto-submitting when it reaches zero. The score and a full review follow.
class TimedMockScreen extends ConsumerStatefulWidget {
  const TimedMockScreen({super.key, required this.paper});

  final PastPaper paper;

  @override
  ConsumerState<TimedMockScreen> createState() => _TimedMockScreenState();
}

class _TimedMockScreenState extends ConsumerState<TimedMockScreen> {
  List<PastPaperQuestion> _questions = const [];

  /// question index -> chosen option index.
  final Map<int, int> _answers = {};
  int _index = 0;

  // Countdown state. `_started` guards the one-time kick-off in build; once
  // `_submitted` flips, the whole screen switches to the results view.
  Timer? _timer;
  late Duration _total;
  Duration _remaining = Duration.zero;
  bool _started = false;
  bool _submitted = false;

  // --- Lifecycle ---

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  // --- Timer & submission ---

  /// Starts the countdown once the questions are in.
  ///
  /// The clock is sized to the paper and ticks once a second; when a single
  /// second is left it auto-submits, so an unfinished paper is still scored
  /// rather than left hanging.
  void _start() {
    _started = true;
    // A minute per question, with a five-minute floor so a short paper still
    // feels like a sitting rather than a sprint.
    final seconds = (_questions.length * 60).clamp(300, 4 * 3600);
    _total = Duration(seconds: seconds);
    _remaining = _total;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (_remaining.inSeconds <= 1) {
        _submit();
      } else {
        setState(() => _remaining -= const Duration(seconds: 1));
      }
    });
  }

  /// Stops the clock and flips to the results view.
  void _submit() {
    _timer?.cancel();
    if (mounted) setState(() => _submitted = true);
  }

  /// Asks before scoring, warning about any questions still left blank.
  Future<void> _confirmSubmit() async {
    final unanswered = _questions.length - _answers.length;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Submit paper?'),
        content: Text(
          unanswered == 0
              ? 'You have answered every question. Submit for your score?'
              : 'You have $unanswered '
                  '${unanswered == 1 ? 'question' : 'questions'} left '
                  'unanswered. Submit anyway?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Keep going'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Submit'),
          ),
        ],
      ),
    );
    if (confirmed ?? false) _submit();
  }

  /// Guards the back gesture. Leaving mid-sitting discards the attempt, so
  /// confirm first; once submitted there is nothing left to lose, so it
  /// returns true straight away.
  Future<bool> _confirmLeave() async {
    if (_submitted) return true;
    final leave = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Leave the mock?'),
        content: const Text(
          'The timer stops and this attempt is lost. Leave anyway?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Stay'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogContext).colorScheme.error,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Leave'),
          ),
        ],
      ),
    );
    return leave ?? false;
  }

  // --- Build ---

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(paperQuestionsProvider(widget.paper.id));
    final loaded = async.value?.items ?? const <PastPaperQuestion>[];
    if (_questions.isEmpty && loaded.isNotEmpty) {
      _questions = loaded;
    }
    // Kick off the timer once, after the questions are in.
    if (_questions.isNotEmpty && !_started) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_started) setState(_start);
      });
    }

    if (_questions.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text(widget.paper.subject)),
        body: Center(
          child: switch (async) {
            AsyncLoading() => const CircularProgressIndicator(),
            _ => Padding(
                padding: const EdgeInsets.all(32),
                child: Text(
                  'These questions could not be loaded. Open this paper once '
                  'while online, then try the mock again.',
                  textAlign: TextAlign.center,
                  style: TextStyle(height: 1.45, color: context.inkMutedColor),
                ),
              ),
          },
        ),
      );
    }

    if (_submitted) {
      return _ResultsView(
        paper: widget.paper,
        questions: _questions,
        answers: _answers,
        timeUsed: _total - _remaining,
      );
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final shouldLeave = await _confirmLeave();
        if (!shouldLeave || !context.mounted) return;
        Navigator.of(context).pop();
      },
      child: _SittingView(
        paper: widget.paper,
        questions: _questions,
        index: _index,
        answers: _answers,
        remaining: _remaining,
        lowTime: _remaining.inSeconds <= 60,
        onSelect: (opt) => setState(() => _answers[_index] = opt),
        onPrev: _index > 0 ? () => setState(() => _index--) : null,
        onNext: _index < _questions.length - 1
            ? () => setState(() => _index++)
            : null,
        onJump: (i) => setState(() => _index = i),
        onSubmit: _confirmSubmit,
      ),
    );
  }
}

/// Formats a duration like a stopwatch: `m:ss`, or `h:mm:ss` past an hour.
String _clock(Duration d) {
  final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
  final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
  final h = d.inHours;
  return h > 0 ? '$h:$m:$s' : '$m:$s';
}

/// The live exam view: one question at a time, a strip of numbered dots to
/// jump around, the running clock in the app bar, and forward/back controls.
class _SittingView extends StatelessWidget {
  const _SittingView({
    required this.paper,
    required this.questions,
    required this.index,
    required this.answers,
    required this.remaining,
    required this.lowTime,
    required this.onSelect,
    required this.onPrev,
    required this.onNext,
    required this.onJump,
    required this.onSubmit,
  });

  final PastPaper paper;
  final List<PastPaperQuestion> questions;
  final int index;
  final Map<int, int> answers;
  final Duration remaining;
  final bool lowTime;
  final ValueChanged<int> onSelect;
  final VoidCallback? onPrev;
  final VoidCallback? onNext;
  final ValueChanged<int> onJump;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final question = questions[index];
    final selected = answers[index];
    final isLast = index == questions.length - 1;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          paper.subject,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        actions: [
          Center(
            child: Container(
              margin: const EdgeInsets.only(right: 12),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: lowTime ? AfriqColors.danger : AfriqColors.purpleSoft,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.timer_outlined,
                    size: 15,
                    color: lowTime ? Colors.white : AfriqColors.purple,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    _clock(remaining),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                      fontFeatures: const [FontFeature.tabularFigures()],
                      color: lowTime ? Colors.white : AfriqColors.purple,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      body: StudyPatternBackground(
        child: Column(
          children: [
            // Question dots: a glance at what's answered and where you are.
            SizedBox(
              height: 44,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                itemCount: questions.length,
                separatorBuilder: (_, _) => const SizedBox(width: 6),
                itemBuilder: (context, i) {
                  final answered = answers.containsKey(i);
                  final current = i == index;
                  return GestureDetector(
                    onTap: () => onJump(i),
                    child: Container(
                      width: 28,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: current
                            ? AfriqColors.purple
                            : answered
                                ? AfriqColors.purpleSoft
                                : Colors.white,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: current
                              ? AfriqColors.purple
                              : AfriqColors.hairline,
                        ),
                      ),
                      child: Text(
                        '${i + 1}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: current
                              ? Colors.white
                              : answered
                                  ? AfriqColors.purple
                                  : context.inkMutedColor,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                children: [
                  Text(
                    'Question ${index + 1} of ${questions.length}',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: context.inkMutedColor,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    question.prompt,
                    style: TextStyle(
                      fontSize: 19,
                      height: 1.4,
                      fontWeight: FontWeight.w700,
                      color: context.inkColor,
                    ),
                  ),
                  const SizedBox(height: 20),
                  for (var i = 0; i < question.options.length; i++) ...[
                    _MockOption(
                      letter: question.letterFor(i),
                      label: question.options[i],
                      selected: selected == i,
                      onTap: () => onSelect(i),
                    ),
                    const SizedBox(height: 10),
                  ],
                ],
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 14),
                child: Row(
                  children: [
                    if (onPrev != null) ...[
                      OutlinedButton(
                        onPressed: onPrev,
                        child: const Icon(Icons.arrow_back_rounded, size: 18),
                      ),
                      const SizedBox(width: 10),
                    ],
                    Expanded(
                      child: isLast
                          ? FilledButton.icon(
                              onPressed: onSubmit,
                              icon: const Icon(Icons.check_rounded, size: 18),
                              label: const Text('Submit paper'),
                            )
                          : FilledButton(
                              onPressed: onNext,
                              child: const Text('Next question'),
                            ),
                    ),
                    if (!isLast) ...[
                      const SizedBox(width: 10),
                      OutlinedButton(
                        onPressed: onSubmit,
                        child: const Text('Submit'),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One selectable answer during the sitting. Deliberately shows no right/wrong
/// colouring — that is withheld until the whole paper is submitted.
class _MockOption extends StatelessWidget {
  const _MockOption({
    required this.letter,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String letter;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      decoration: BoxDecoration(
        color: selected ? AfriqColors.purpleSoft : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: selected ? AfriqColors.purple : AfriqColors.hairline,
          width: selected ? 2 : 1,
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
                  decoration: BoxDecoration(
                    color:
                        selected ? AfriqColors.purple : const Color(0xFFF1EFF6),
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    letter,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: selected ? Colors.white : context.inkMutedColor,
                    ),
                  ),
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

/// The scored result of a finished mock, with a per-question review.
class _ResultsView extends StatelessWidget {
  const _ResultsView({
    required this.paper,
    required this.questions,
    required this.answers,
    required this.timeUsed,
  });

  final PastPaper paper;
  final List<PastPaperQuestion> questions;
  final Map<int, int> answers;
  final Duration timeUsed;

  int get _correct {
    var n = 0;
    for (var i = 0; i < questions.length; i++) {
      if (answers[i] == questions[i].correctIndex) n++;
    }
    return n;
  }

  @override
  Widget build(BuildContext context) {
    final total = questions.length;
    final correct = _correct;
    final percent = total == 0 ? 0 : ((correct / total) * 100).round();
    final pass = percent >= 50;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mock result'),
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.close_rounded),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
      body: StudyPatternBackground(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
          children: [
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                gradient: AfriqColors.purpleField,
                borderRadius: BorderRadius.circular(20),
                boxShadow: AfriqColors.liftedShadow,
              ),
              child: Row(
                children: [
                  Container(
                    height: 76,
                    width: 76,
                    decoration: BoxDecoration(
                      color: pass ? AfriqColors.gold : AfriqColors.purpleMid,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      '$percent%',
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(width: 18),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '$correct / $total correct',
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Time used: ${_clock(timeUsed)}',
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.white.withValues(alpha: 0.85),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Review',
              style: Theme.of(context)
                  .textTheme
                  .titleSmall
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            for (var i = 0; i < questions.length; i++) ...[
              _ReviewCard(
                number: i + 1,
                question: questions[i],
                chosen: answers[i],
              ),
              const SizedBox(height: 10),
            ],
          ],
        ),
      ),
    );
  }
}

/// One question in the post-submit review: the prompt, every option marked up
/// as correct/chosen/other, and the explanation when the paper carries one.
class _ReviewCard extends StatelessWidget {
  const _ReviewCard({
    required this.number,
    required this.question,
    required this.chosen,
  });

  final int number;
  final PastPaperQuestion question;
  final int? chosen;

  @override
  Widget build(BuildContext context) {
    final answeredCorrectly = chosen == question.correctIndex;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: AfriqColors.softShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AfriqColors.purpleSoft,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  'Q$number',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    color: AfriqColors.purple,
                  ),
                ),
              ),
              const Spacer(),
              Icon(
                answeredCorrectly
                    ? Icons.check_circle_rounded
                    : (chosen == null
                        ? Icons.remove_circle_outline_rounded
                        : Icons.cancel_rounded),
                size: 20,
                color: answeredCorrectly
                    ? AfriqColors.success
                    : (chosen == null
                        ? context.inkMutedColor
                        : AfriqColors.danger),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            question.prompt,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              height: 1.35,
              color: context.inkColor,
            ),
          ),
          const SizedBox(height: 10),
          for (var i = 0; i < question.options.length; i++)
            _ReviewOption(
              text: question.options[i],
              isCorrect: i == question.correctIndex,
              isChosen: i == chosen,
            ),
          if (question.explanation != null) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AfriqColors.goldSoft,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                question.explanation!,
                style: const TextStyle(
                  fontSize: 13,
                  height: 1.45,
                  color: AfriqColors.goldInk,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// One answer line in the review: green for the correct option, red for a
/// wrong choice the student made, plain for the rest.
class _ReviewOption extends StatelessWidget {
  const _ReviewOption({
    required this.text,
    required this.isCorrect,
    required this.isChosen,
  });

  final String text;
  final bool isCorrect;
  final bool isChosen;

  @override
  Widget build(BuildContext context) {
    final (Color color, IconData icon) = isCorrect
        ? (AfriqColors.success, Icons.check_circle_rounded)
        : isChosen
            ? (AfriqColors.danger, Icons.cancel_rounded)
            : (context.inkMutedColor, Icons.circle_outlined);

    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 13.5,
                height: 1.3,
                color: isCorrect || isChosen ? color : context.inkColor,
                fontWeight:
                    isCorrect || isChosen ? FontWeight.w700 : FontWeight.w400,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
