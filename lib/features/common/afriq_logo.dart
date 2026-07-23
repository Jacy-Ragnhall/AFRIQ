import 'package:flutter/material.dart';

import '../../core/theme/afriq_colors.dart';

/// The AFRIQ shield, from the brand artwork.
///
/// Ships as an image rather than being drawn in code so it is the real mark
/// rather than an approximation of it. The asset is transparent, so it sits on
/// any background.
class AfriqLogo extends StatelessWidget {
  const AfriqLogo({super.key, this.size = 32, this.showWordmark = true});

  final double size;

  /// Whether to show the AFRIQ name beside the shield. The shield alone is
  /// used where space is tight or the name is already on screen.
  final bool showWordmark;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final mark = Image.asset(
      'assets/brand/afriq_mark.png',
      height: size,
      width: size,
      fit: BoxFit.contain,
      // The shield is the brand's anchor; if the asset is ever missing, a
      // blank space is less confusing than a broken-image glyph.
      errorBuilder: (_, _, _) => SizedBox(height: size, width: size),
    );

    if (!showWordmark) return mark;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        mark,
        SizedBox(width: size * 0.26),
        Text(
          'AFRIQ',
          style: TextStyle(
            fontSize: size * 0.58,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.4,
            color: isDark ? Colors.white : AfriqColors.purple,
          ),
        ),
      ],
    );
  }
}

/// The full AFRIQ lockup — shield, name and tagline.
///
/// For the places that should carry the whole identity: the empty library,
/// the profile screen, and any future sign-in screen.
class AfriqLockup extends StatelessWidget {
  const AfriqLockup({super.key, this.width = 200});

  final double width;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/brand/afriq_logo.png',
      width: width,
      fit: BoxFit.contain,
      errorBuilder: (_, _, _) => SizedBox(width: width),
    );
  }
}
