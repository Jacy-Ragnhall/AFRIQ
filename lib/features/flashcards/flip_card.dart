import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/afriq_colors.dart';

/// A card that flips in 3D between a question face and an answer face.
///
/// The flip is a real perspective rotation, not a cross-fade: the card turns
/// around its vertical axis with the far edge foreshortened, which is what
/// makes it read as a physical object rather than two stacked panels.
///
/// The back face has to be counter-rotated. Without that it renders mirrored,
/// because it is being viewed from behind once the card passes 90 degrees.
class FlipCard extends StatefulWidget {
  const FlipCard({
    super.key,
    required this.showBack,
    required this.front,
    required this.back,
    this.onTap,
  });

  /// Which face should be showing. Changing this animates the flip.
  final bool showBack;

  final Widget front;
  final Widget back;

  final VoidCallback? onTap;

  @override
  State<FlipCard> createState() => _FlipCardState();
}

class _FlipCardState extends State<FlipCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _turn;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
      value: widget.showBack ? 1 : 0,
    );
    // easeOutBack overshoots slightly at the end, which gives the card a
    // small settle instead of stopping dead.
    _turn = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInOutCubic,
    );
  }

  @override
  void didUpdateWidget(FlipCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.showBack != oldWidget.showBack) {
      if (widget.showBack) {
        _controller.forward();
      } else {
        _controller.reverse();
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      child: AnimatedBuilder(
        animation: _turn,
        builder: (context, _) {
          final angle = _turn.value * math.pi;
          final isBackVisible = _turn.value >= 0.5;

          // Lift the card slightly at the midpoint of the turn so it appears
          // to rise off the surface as it rotates.
          final lift = math.sin(_turn.value * math.pi);

          return Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              // Perspective: the smaller the value the stronger the effect.
              // 0.0012 is enough to read as depth without distorting text.
              ..setEntry(3, 2, 0.0012)
              ..translateByDouble(0.0, -10.0 * lift, 0.0, 1.0)
              ..rotateY(angle)
              ..scaleByDouble(
                1.0 + 0.04 * lift,
                1.0 + 0.04 * lift,
                1.0,
                1.0,
              ),
            child: isBackVisible
                // Counter-rotate so the back face reads the right way round.
                ? Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.identity()..rotateY(math.pi),
                    child: widget.back,
                  )
                : widget.front,
          );
        },
      ),
    );
  }
}

/// The visual shell shared by both faces of a flashcard.
class FlashcardFace extends StatelessWidget {
  const FlashcardFace({
    super.key,
    required this.child,
    required this.isAnswer,
  });

  final Widget child;

  /// Answer faces are gold, question faces purple — the colour alone tells a
  /// student which side they are looking at.
  final bool isAnswer;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient:
            isAnswer ? AfriqColors.goldField : AfriqColors.purpleField,
        borderRadius: BorderRadius.circular(28),
        boxShadow:
            isAnswer ? AfriqColors.goldShadow : AfriqColors.liftedShadow,
        border: isAnswer
            ? Border.all(color: AfriqColors.goldLight.withValues(alpha: 0.6))
            : null,
      ),
      child: Stack(
        children: [
          // A soft radial highlight in the top-left corner, which is what
          // stops a large flat gradient looking like dead plastic.
          Positioned.fill(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(28),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(-0.7, -0.9),
                    radius: 1.2,
                    colors: [
                      Colors.white.withValues(alpha: isAnswer ? 0.5 : 0.14),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(28),
            child: child,
          ),
        ],
      ),
    );
  }
}

/// The stack of cards sitting behind the active one.
///
/// Two peeking edges are enough to communicate "there are more to come";
/// more than that turns into visual noise on a small screen.
class CardStackBackdrop extends StatelessWidget {
  const CardStackBackdrop({super.key, required this.remaining});

  /// How many cards are left after the current one.
  final int remaining;

  @override
  Widget build(BuildContext context) {
    final layers = math.min(remaining, 2);
    if (layers <= 0) return const SizedBox.shrink();

    return Stack(
      alignment: Alignment.topCenter,
      children: [
        for (var i = layers; i >= 1; i--)
          Positioned(
            top: i * 10.0,
            left: i * 10.0,
            right: i * 10.0,
            bottom: -i * 4.0,
            child: Container(
              decoration: BoxDecoration(
                color: AfriqColors.purpleMid.withValues(
                  alpha: 0.28 - (i * 0.09),
                ),
                borderRadius: BorderRadius.circular(28),
              ),
            ),
          ),
      ],
    );
  }
}
