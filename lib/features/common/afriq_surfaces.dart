import 'package:flutter/material.dart';

import '../../core/theme/afriq_colors.dart';
import 'study_pattern_background.dart';

/// Which brand treatment an icon tile wears.
enum TileTone {
  /// Purple gradient. The default, for anything structural.
  purple,

  /// Gold gradient. Reserved for generated study material — the things a
  /// student earns rather than files they added.
  gold,
}

/// The rounded, gradient-filled icon square used on every card in the app.
///
/// Exists so notebooks, decks, quizzes and audio overviews share one visual
/// language: four separately hand-rolled coloured squares is how a UI starts
/// looking assembled rather than designed.
class AfriqIconTile extends StatelessWidget {
  const AfriqIconTile({
    super.key,
    required this.icon,
    this.tone = TileTone.purple,
    this.size = 44,
  });

  final IconData icon;
  final TileTone tone;
  final double size;

  @override
  Widget build(BuildContext context) {
    final isGold = tone == TileTone.gold;

    return Container(
      height: size,
      width: size,
      decoration: BoxDecoration(
        gradient: isGold ? AfriqColors.goldField : AfriqColors.purpleField,
        borderRadius: BorderRadius.circular(size * 0.3),
        border: isGold
            ? Border.all(color: AfriqColors.goldLight.withValues(alpha: 0.7))
            : null,
        boxShadow: [
          BoxShadow(
            color: (isGold ? AfriqColors.gold : AfriqColors.purple)
                .withValues(alpha: 0.22),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Icon(
        icon,
        size: size * 0.48,
        color: isGold ? AfriqColors.goldInk : Colors.white,
      ),
    );
  }
}

/// A small pill used for counts, statuses and tags.
class AfriqPill extends StatelessWidget {
  const AfriqPill({
    super.key,
    required this.label,
    this.background,
    this.foreground,
    this.icon,
  });

  final String label;
  final Color? background;
  final Color? foreground;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final bg = background ?? AfriqColors.purpleSoft;
    final fg = foreground ?? AfriqColors.purple;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: fg),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}

/// The page background used across the app.
///
/// A barely-there purple wash rather than flat white: it gives the white cards
/// something to sit on, which is what makes them read as raised.
class AfriqCanvas extends StatelessWidget {
  const AfriqCanvas({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final isLight = Theme.of(context).brightness == Brightness.light;

    // Light mode gets the study-doodle pattern; dark mode (currently off) keeps
    // a plain fill until its colours are audited.
    if (isLight) return StudyPatternBackground(child: child);

    return Container(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: child,
    );
  }
}

/// A section heading with an optional trailing action.
class AfriqSectionHeader extends StatelessWidget {
  const AfriqSectionHeader({
    super.key,
    required this.title,
    this.count,
    this.action,
  });

  final String title;
  final int? count;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w800,
            color: context.inkColor,
            letterSpacing: -0.1,
          ),
        ),
        if (count != null) ...[
          const SizedBox(width: 8),
          AfriqPill(label: '$count'),
        ],
        const Spacer(),
        // Null-aware element: the trailing action is included only when set.
        ?action,
      ],
    );
  }
}
