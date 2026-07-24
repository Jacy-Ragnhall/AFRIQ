import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/theme/afriq_colors.dart';
import '../../domain/models/past_paper.dart';
import 'pdf_viewer_screen.dart';

/// Work through a past paper question by question.
///
/// Unlike a generated quiz this is not scored against a stored attempt: past
/// papers are for practice and reference, and a student may want to read the
/// answer immediately rather than be tested. Both are supported — reveal at
/// any time, or answer first.
class PaperPracticeScreen extends ConsumerStatefulWidget {
  const PaperPracticeScreen({super.key, required this.paper});

  final PastPaper paper;

  @override
  ConsumerState<PaperPracticeScreen> createState() =>
      _PaperPracticeScreenState();
}

class _PaperPracticeScreenState extends ConsumerState<PaperPracticeScreen> {
  /// Populated once the questions load. Held in state rather than read from
  /// the provider on every build, so answering does not reset progress.
  List<PastPaperQuestion> _questions = const [];

  int _index = 0;

  /// The option tapped for the current question, if any.
  int? _selected;

  /// Whether the answer is showing.
  bool _revealed = false;

  /// Correct answers so far, for the running tally.
  int _correct = 0;
  int _answered = 0;

  PastPaperQuestion get _question => _questions[_index];

  void _select(int i) {
    if (_revealed) return;
    setState(() => _selected = i);
  }

  void _reveal() {
    if (_revealed) return;
    setState(() {
      _revealed = true;
      // Only counts toward the tally if they actually committed to an answer.
      if (_selected != null) {
        _answered++;
        if (_selected == _question.correctIndex) _correct++;
      }
    });
  }

  void _next() {
    if (_index >= _questions.length - 1) return;
    setState(() {
      _index++;
      _selected = null;
      _revealed = false;
    });
  }

  void _previous() {
    if (_index <= 0) return;
    setState(() {
      _index--;
      _selected = null;
      _revealed = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(paperQuestionsProvider(widget.paper.id));

    // Adopt the loaded questions once, without clobbering answers in progress
    // if the provider re-emits.
    final loaded = async.value?.items ?? const <PastPaperQuestion>[];
    if (_questions.isEmpty && loaded.isNotEmpty) {
      _questions = loaded;
    }

    if (_questions.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text(widget.paper.subject)),
        body: Center(
          child: switch (async) {
            AsyncLoading() => const CircularProgressIndicator(),
            _ => const Padding(
                padding: EdgeInsets.all(32),
                child: Text(
                  'These questions could not be loaded. Connect to the '
                  'internet and open this paper once — after that it works '
                  'offline.',
                  textAlign: TextAlign.center,
                  style: TextStyle(height: 1.45, color: AfriqColors.inkMuted),
                ),
              ),
          },
        ),
      );
    }

    final isLast = _index == _questions.length - 1;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.paper.subject,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            Text(
              widget.paper.subtitle,
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w500,
                color: AfriqColors.inkMuted,
              ),
            ),
          ],
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(3),
          child: LinearProgressIndicator(
            value: (_index + 1) / _questions.length,
            minHeight: 3,
          ),
        ),
        actions: [
          if (widget.paper.hasPdf)
            IconButton(
              icon: const Icon(Icons.picture_as_pdf_rounded, size: 21),
              tooltip: 'View the original paper',
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => PdfViewerScreen(paper: widget.paper),
                ),
              ),
            ),
          if (_answered > 0)
            Center(
              child: Padding(
                padding: const EdgeInsets.only(right: 16),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: AfriqColors.successSoft,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '$_correct/$_answered',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: AfriqColors.successInk,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(gradient: AfriqColors.canvasWash),
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: AfriqColors.purpleSoft,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'Q${_question.number}',
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w900,
                            color: AfriqColors.purple,
                          ),
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '${_index + 1} of ${_questions.length}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AfriqColors.inkMuted,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    _question.prompt,
                    style: const TextStyle(
                      fontSize: 19,
                      height: 1.4,
                      fontWeight: FontWeight.w700,
                      color: AfriqColors.ink,
                    ),
                  ),
                  const SizedBox(height: 20),
                  for (var i = 0; i < _question.options.length; i++) ...[
                    _OptionTile(
                      letter: _question.letterFor(i),
                      label: _question.options[i],
                      state: _stateFor(i),
                      onTap: () => _select(i),
                    ),
                    const SizedBox(height: 10),
                  ],
                  if (_revealed && _question.explanation != null) ...[
                    const SizedBox(height: 8),
                    _ExaminerNote(text: _question.explanation!),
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
                    if (_index > 0) ...[
                      OutlinedButton(
                        onPressed: _previous,
                        child: const Icon(Icons.arrow_back_rounded, size: 18),
                      ),
                      const SizedBox(width: 10),
                    ],
                    Expanded(
                      child: _revealed
                          ? FilledButton(
                              onPressed: isLast ? null : _next,
                              child: Text(
                                isLast ? 'End of paper' : 'Next question',
                              ),
                            )
                          : FilledButton(
                              // The answer is gated behind actually answering:
                              // a student must choose an option before it, and
                              // the explanation, are revealed.
                              onPressed: _selected == null ? null : _reveal,
                              child: const Text('Check answer'),
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  _OptionState _stateFor(int index) {
    if (!_revealed) {
      return _selected == index ? _OptionState.selected : _OptionState.idle;
    }
    if (index == _question.correctIndex) return _OptionState.correct;
    if (index == _selected) return _OptionState.wrong;
    return _OptionState.idle;
  }
}

enum _OptionState { idle, selected, correct, wrong }

class _OptionTile extends StatelessWidget {
  const _OptionTile({
    required this.letter,
    required this.label,
    required this.state,
    required this.onTap,
  });

  final String letter;
  final String label;
  final _OptionState state;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (Color border, Color background, Color badge, Color badgeText) =
        switch (state) {
      _OptionState.idle => (
          AfriqColors.hairline,
          Colors.white,
          const Color(0xFFF1EFF6),
          AfriqColors.inkMuted,
        ),
      _OptionState.selected => (
          AfriqColors.purple,
          AfriqColors.purpleSoft,
          AfriqColors.purple,
          Colors.white,
        ),
      _OptionState.correct => (
          AfriqColors.success,
          AfriqColors.successSoft,
          AfriqColors.success,
          Colors.white,
        ),
      _OptionState.wrong => (
          AfriqColors.danger,
          const Color(0xFFFDECEA),
          AfriqColors.danger,
          Colors.white,
        ),
    };

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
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
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  height: 26,
                  width: 26,
                  decoration: BoxDecoration(color: badge, shape: BoxShape.circle),
                  alignment: Alignment.center,
                  child: switch (state) {
                    _OptionState.correct => const Icon(
                        Icons.check_rounded,
                        size: 16,
                        color: Colors.white,
                      ),
                    _OptionState.wrong => const Icon(
                        Icons.close_rounded,
                        size: 16,
                        color: Colors.white,
                      ),
                    _ => Text(
                        letter,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: badgeText,
                        ),
                      ),
                  },
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    label,
                    style: const TextStyle(
                      fontSize: 15,
                      height: 1.35,
                      color: AfriqColors.ink,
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

/// The worked explanation. Styled as a distinct note because it is the part
/// that actually teaches, not an afterthought under the answer.
class _ExaminerNote extends StatelessWidget {
  const _ExaminerNote({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: AfriqColors.goldField,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AfriqColors.goldLight.withValues(alpha: 0.7),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.school_rounded,
                size: 15,
                color: AfriqColors.goldInk,
              ),
              const SizedBox(width: 7),
              Text(
                'WHY THIS ANSWER',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.9,
                  color: AfriqColors.goldInk,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            text,
            style: const TextStyle(
              fontSize: 14,
              height: 1.5,
              color: AfriqColors.ink,
            ),
          ),
        ],
      ),
    );
  }
}
