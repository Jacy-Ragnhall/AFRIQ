import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/afriq_colors.dart';
import '../common/study_pattern_background.dart';
import '../../domain/models/flashcard.dart';
import '../../l10n/app_localizations.dart';
import 'flip_card.dart';
import 'study_session.dart';

/// The study session: a 3D card that flips to reveal the answer, then a grade.
class StudyScreen extends ConsumerWidget {
  const StudyScreen({super.key, required this.deckId, required this.deckTitle});

  final String deckId;
  final String deckTitle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(studySessionProvider(deckId));
    final notifier = ref.read(studySessionProvider(deckId).notifier);

    return Scaffold(
      extendBodyBehindAppBar: false,
      appBar: AppBar(
        title: Text(deckTitle),
        actions: [
          if (!state.loading && !state.isFinished && state.total > 0)
            Center(
              child: Padding(
                padding: const EdgeInsets.only(right: 18),
                child: _CountPill(current: state.index + 1, total: state.total),
              ),
            ),
        ],
      ),
      body: StudyPatternBackground(
        child: switch (state) {
          StudySessionState(loading: true) =>
            const Center(child: CircularProgressIndicator()),
          StudySessionState(total: 0) => const _NothingDue(),
          StudySessionState(isFinished: true) =>
            _SessionComplete(state: state, onRestart: notifier.restart),
          _ => _CardStage(
              state: state,
              onReveal: notifier.revealAnswer,
              onGrade: notifier.grade,
            ),
        },
      ),
    );
  }
}

/// Progress as a pill rather than plain text, so it reads as a status chip.
class _CountPill extends StatelessWidget {
  const _CountPill({required this.current, required this.total});

  final int current;
  final int total;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
      decoration: BoxDecoration(
        color: AfriqColors.purpleSoft,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        l10n.deckCountProgress(current, total),
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w800,
          color: AfriqColors.purple,
        ),
      ),
    );
  }
}

/// Holds the card stack, the flip, and the swipe gesture.
class _CardStage extends StatefulWidget {
  const _CardStage({
    required this.state,
    required this.onReveal,
    required this.onGrade,
  });

  final StudySessionState state;
  final VoidCallback onReveal;
  final void Function(ReviewGrade) onGrade;

  @override
  State<_CardStage> createState() => _CardStageState();
}

class _CardStageState extends State<_CardStage>
    with SingleTickerProviderStateMixin {
  /// Horizontal drag offset of the top card, in logical pixels.
  double _dragX = 0;

  /// Distance past which a release counts as a swipe rather than a nudge.
  static const double _swipeThreshold = 110;

  late final AnimationController _entry;

  @override
  void initState() {
    super.initState();
    _entry = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 340),
    )..forward();
  }

  @override
  void didUpdateWidget(_CardStage oldWidget) {
    super.didUpdateWidget(oldWidget);
    // A new card slides in from the deck rather than appearing in place.
    if (widget.state.index != oldWidget.state.index) {
      _dragX = 0;
      _entry.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _entry.dispose();
    super.dispose();
  }

  void _onDragUpdate(DragUpdateDetails d) {
    // Swiping only grades once the answer is visible — grading a card you
    // have not seen the answer to is meaningless.
    if (!widget.state.answerRevealed) return;
    setState(() => _dragX += d.delta.dx);
  }

  void _onDragEnd(DragEndDetails d) {
    if (!widget.state.answerRevealed) return;

    if (_dragX.abs() >= _swipeThreshold) {
      // Right means recalled, left means forgotten — the two grades worth
      // having a gesture for. Hard and Easy stay as explicit buttons.
      final grade =
          _dragX > 0 ? ReviewGrade.good : ReviewGrade.forgot;
      widget.onGrade(grade);
    }
    setState(() => _dragX = 0);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = widget.state;
    final card = state.current!;
    final revealed = state.answerRevealed;

    // Rotate slightly with the drag, pivoting from below the card, which is
    // how a real card behaves when pushed at its edge.
    final tilt = (_dragX / 1400).clamp(-0.12, 0.12);
    final swipeProgress = (_dragX.abs() / _swipeThreshold).clamp(0.0, 1.0);

    return Column(
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
            child: Stack(
              alignment: Alignment.center,
              children: [
                CardStackBackdrop(remaining: state.total - state.index - 1),

                // Swipe affordances behind the card.
                if (revealed) ...[
                  Positioned(
                    left: 8,
                    child: _SwipeHint(
                      icon: Icons.refresh_rounded,
                      label: l10n.deckForgot,
                      color: Theme.of(context).colorScheme.error,
                      opacity: _dragX < 0 ? swipeProgress : 0,
                    ),
                  ),
                  Positioned(
                    right: 8,
                    child: _SwipeHint(
                      icon: Icons.check_circle_rounded,
                      label: l10n.deckGotIt,
                      color: AfriqColors.success,
                      opacity: _dragX > 0 ? swipeProgress : 0,
                    ),
                  ),
                ],

                GestureDetector(
                  onHorizontalDragUpdate: _onDragUpdate,
                  onHorizontalDragEnd: _onDragEnd,
                  child: AnimatedBuilder(
                    animation: _entry,
                    builder: (context, child) {
                      final t = Curves.easeOutCubic.transform(_entry.value);
                      return Transform.translate(
                        offset: Offset(_dragX, (1 - t) * 26),
                        child: Transform.rotate(
                          angle: tilt,
                          child: Opacity(opacity: t, child: child),
                        ),
                      );
                    },
                    child: FlipCard(
                      showBack: revealed,
                      onTap: revealed ? null : widget.onReveal,
                      front: _QuestionFace(card: card),
                      back: _AnswerFace(card: card),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
            child: revealed
                ? _GradeButtons(onGrade: widget.onGrade)
                : const _RevealHint(),
          ),
        ),
      ],
    );
  }
}

/// The front of the card: the prompt, an optional hint, and a leech chip.
class _QuestionFace extends StatelessWidget {
  const _QuestionFace({required this.card});

  final Flashcard card;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return FlashcardFace(
      isAnswer: false,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _FaceLabel(text: l10n.deckQuestion, onDark: true),
              const Spacer(),
              if (card.isLeech) const _LeechChip(),
            ],
          ),
          const Spacer(),
          Flexible(
            flex: 6,
            child: SingleChildScrollView(
              child: Text(
                card.question,
                style: const TextStyle(
                  fontSize: 23,
                  height: 1.35,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                  letterSpacing: -0.3,
                ),
              ),
            ),
          ),
          if (card.hint != null) ...[
            const SizedBox(height: 18),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.lightbulb_outline_rounded,
                  size: 16,
                  color: AfriqColors.goldLight,
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    card.hint!,
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.4,
                      color: Colors.white.withValues(alpha: 0.82),
                    ),
                  ),
                ),
              ],
            ),
          ],
          const Spacer(),
        ],
      ),
    );
  }
}

/// The back of the card: the answer, plus the source it was drawn from.
class _AnswerFace extends StatelessWidget {
  const _AnswerFace({required this.card});

  final Flashcard card;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return FlashcardFace(
      isAnswer: true,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _FaceLabel(text: l10n.deckAnswer, onDark: false),
          const Spacer(),
          Flexible(
            flex: 6,
            child: SingleChildScrollView(
              child: Text(
                card.answer,
                style: TextStyle(
                  fontSize: 20,
                  height: 1.5,
                  fontWeight: FontWeight.w600,
                  color: context.inkColor,
                ),
              ),
            ),
          ),
          if (card.sourceTitle != null) ...[
            const SizedBox(height: 16),
            Text(
              l10n.deckFromSource(card.sourceTitle!),
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: AfriqColors.goldInk,
              ),
            ),
          ],
          const Spacer(),
        ],
      ),
    );
  }
}

/// Small caps label identifying which face is showing.
class _FaceLabel extends StatelessWidget {
  const _FaceLabel({required this.text, required this.onDark});

  final String text;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: onDark
            ? Colors.white.withValues(alpha: 0.16)
            : AfriqColors.gold.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w900,
          letterSpacing: 1.1,
          color: onDark ? Colors.white : AfriqColors.goldInk,
        ),
      ),
    );
  }
}

/// Flags a "leech" — a card the student keeps forgetting, in SM-2 terms.
class _LeechChip extends StatelessWidget {
  const _LeechChip();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: AfriqColors.goldLight.withValues(alpha: 0.25),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        l10n.deckTricky,
        style: const TextStyle(
          fontSize: 9.5,
          fontWeight: FontWeight.w900,
          letterSpacing: 0.9,
          color: AfriqColors.goldLight,
        ),
      ),
    );
  }
}

/// Shown under the question face, telling the student what to do.
class _RevealHint extends StatelessWidget {
  const _RevealHint();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.touch_app_rounded,
              size: 16,
              color: context.inkMutedColor,
            ),
            const SizedBox(width: 7),
            Text(
              l10n.deckTapToReveal,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: context.inkMutedColor,
              ),
            ),
          ],
        ),
        const SizedBox(height: 52),
      ],
    );
  }
}

/// Fades in behind the card as it is dragged toward a grade.
class _SwipeHint extends StatelessWidget {
  const _SwipeHint({
    required this.icon,
    required this.label,
    required this.color,
    required this.opacity,
  });

  final IconData icon;
  final String label;
  final Color color;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: opacity,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            height: 56,
            width: 56,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.16),
              shape: BoxShape.circle,
              border: Border.all(color: color, width: 2),
            ),
            child: Icon(icon, color: color, size: 26),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

/// The four SM-2 grades.
///
/// Ordered worst to best left to right, matching the swipe directions so the
/// gesture and the buttons teach the same mental model.
class _GradeButtons extends StatelessWidget {
  const _GradeButtons({required this.onGrade});

  final void Function(ReviewGrade) onGrade;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          l10n.deckHowWell,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: context.inkMutedColor,
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            for (final grade in ReviewGrade.values) ...[
              Expanded(
                child: _GradeButton(
                  grade: grade,
                  onPressed: () => onGrade(grade),
                ),
              ),
              if (grade != ReviewGrade.easy) const SizedBox(width: 8),
            ],
          ],
        ),
      ],
    );
  }
}

/// One grade button, coloured by how the recall went (red to green).
class _GradeButton extends StatelessWidget {
  const _GradeButton({required this.grade, required this.onPressed});

  final ReviewGrade grade;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final (Color background, Color foreground) = switch (grade) {
      ReviewGrade.forgot => (
          theme.colorScheme.errorContainer,
          theme.colorScheme.onErrorContainer,
        ),
      ReviewGrade.hard => (AfriqColors.goldSoft, AfriqColors.goldInk),
      ReviewGrade.good => (AfriqColors.purpleSoft, AfriqColors.purple),
      ReviewGrade.easy => (AfriqColors.successSoft, AfriqColors.successInk),
    };

    return Material(
      color: background,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          height: 54,
          alignment: Alignment.center,
          child: Text(
            grade.label,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 13.5,
              color: foreground,
            ),
          ),
        ),
      ),
    );
  }
}

/// Empty state: nothing to study because every card is scheduled for later.
class _NothingDue extends StatelessWidget {
  const _NothingDue();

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
            Container(
              height: 84,
              width: 84,
              decoration: const BoxDecoration(
                color: AfriqColors.successSoft,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.check_rounded,
                size: 40,
                color: AfriqColors.success,
              ),
            ),
            const SizedBox(height: 20),
            Text(l10n.deckNothingDue, style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(
              l10n.deckNothingDueMessage,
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

/// Shown once the last due card is graded: the session summary and next steps.
class _SessionComplete extends StatelessWidget {
  const _SessionComplete({required this.state, required this.onRestart});

  final StudySessionState state;
  final Future<void> Function() onRestart;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              height: 108,
              width: 108,
              decoration: BoxDecoration(
                gradient: AfriqColors.goldSweep,
                shape: BoxShape.circle,
                boxShadow: AfriqColors.goldShadow,
              ),
              child: const Icon(
                Icons.emoji_events_rounded,
                size: 52,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 24),
            Text(l10n.deckSessionComplete, style: theme.textTheme.headlineSmall),
            const SizedBox(height: 10),
            Text(
              l10n.deckSessionSummary(state.reviewed, state.accuracyPercent),
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(l10n.deckDone),
              ),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: onRestart,
              child: Text(l10n.deckStudyAgain),
            ),
          ],
        ),
      ),
    );
  }
}
