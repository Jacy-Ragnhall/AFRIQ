import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/afriq_colors.dart';

/// The app's background: a faint, tiled scatter of study objects.
///
/// The same idea as WhatsApp's chat wallpaper — a very low-contrast doodle
/// pattern that gives the surface texture without competing with content —
/// but the doodles are study things: books, a graduation cap, a flask, a
/// calculator, a pencil, maths symbols. Content sits on white cards that float
/// above it, so the pattern only ever shows in the gutters.
///
/// Drawn rather than shipped as an image: it is resolution-independent, needs
/// no asset, and its layout is deterministic, so it never reflows or flickers
/// on a rebuild.
class StudyPatternBackground extends StatelessWidget {
  const StudyPatternBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return DecoratedBox(
      decoration: isDark
          ? BoxDecoration(color: Theme.of(context).scaffoldBackgroundColor)
          : const BoxDecoration(gradient: AfriqColors.canvasWash),
      child: CustomPaint(
        // In dark mode the doodles lift off the background rather than sitting
        // on it: a dark purple at 5% on near-black is invisible, so they are
        // drawn in a pale tint instead.
        painter: _StudyPatternPainter(dark: isDark),
        // The pattern is static, so let the engine rasterise it once and cache
        // the layer instead of repainting every frame.
        isComplex: true,
        willChange: false,
        child: child,
      ),
    );
  }
}

class _StudyPatternPainter extends CustomPainter {
  const _StudyPatternPainter({required this.dark});

  final bool dark;

  // All const IconData, so the icon tree-shaker keeps their glyphs even though
  // they are painted by code point rather than through an Icon widget.
  static const List<IconData> _icons = [
    Icons.menu_book_rounded,
    Icons.school_rounded,
    Icons.science_rounded,
    Icons.calculate_rounded,
    Icons.edit_rounded,
    Icons.functions_rounded,
    Icons.biotech_rounded,
    Icons.lightbulb_rounded,
    Icons.public_rounded,
    Icons.history_edu_rounded,
    Icons.architecture_rounded,
    Icons.auto_stories_rounded,
    Icons.rule_rounded,
    Icons.emoji_objects_rounded,
  ];

  /// Grid spacing. Larger = sparser.
  static const double _cell = 82;

  @override
  void paint(Canvas canvas, Size size) {
    final cols = (size.width / _cell).ceil() + 2;
    final rows = (size.height / _cell).ceil() + 2;

    for (var r = -1; r < rows; r++) {
      for (var c = -1; c < cols; c++) {
        // A stable pseudo-random value per cell, so which icon, where, and at
        // what angle is fixed for a given position — no shimmer on rebuild.
        final hash = (r * 928371 + c * 122317) & 0x7fffffff;

        final icon = _icons[hash % _icons.length];
        // Offset every other row half a cell, so the grid does not read as
        // rigid columns — the same brick trick WhatsApp's pattern uses.
        final brick = r.isOdd ? _cell / 2 : 0.0;
        final jitterX = (hash % 19) - 9.0;
        final jitterY = ((hash >> 5) % 19) - 9.0;
        final cx = c * _cell + brick + _cell / 2 + jitterX;
        final cy = r * _cell + _cell / 2 + jitterY;

        final angle = (((hash >> 9) % 45) - 22) * math.pi / 180.0;
        final iconSize = 22.0 + (hash >> 3) % 9; // 22–30
        // Bold, visible doodles (about 30% opacity — 70% transparent) with a
        // slight variance so the scatter does not look mechanically uniform.
        final alpha = 0.28 + ((hash >> 7) % 3) * 0.02; // ~0.28–0.32

        final painter = TextPainter(
          textDirection: TextDirection.ltr,
          text: TextSpan(
            text: String.fromCharCode(icon.codePoint),
            style: TextStyle(
              fontSize: iconSize,
              fontFamily: icon.fontFamily,
              package: icon.fontPackage,
              color: dark
                  ? Colors.white.withValues(alpha: alpha * 0.9)
                  : AfriqColors.purple.withValues(alpha: alpha),
            ),
          ),
        )..layout();

        canvas.save();
        canvas.translate(cx, cy);
        canvas.rotate(angle);
        painter.paint(canvas, Offset(-painter.width / 2, -painter.height / 2));
        canvas.restore();
      }
    }
  }

  @override
  bool shouldRepaint(_StudyPatternPainter oldDelegate) =>
      oldDelegate.dark != dark;
}
