import 'package:flutter/material.dart';

import '../../core/theme/afriq_colors.dart';

/// The AFRIQ wordmark: a rounded purple tile holding a gold "A", beside the
/// name. Drawn rather than shipped as an image so it stays crisp at any size
/// and adds nothing to the download.
class AfriqLogo extends StatelessWidget {
  const AfriqLogo({super.key, this.size = 32, this.showWordmark = true});

  final double size;
  final bool showWordmark;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final mark = Container(
      height: size,
      width: size,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AfriqColors.purpleMid, AfriqColors.purpleDark],
        ),
        borderRadius: BorderRadius.circular(size * 0.28),
      ),
      alignment: Alignment.center,
      child: Text(
        'A',
        style: TextStyle(
          fontSize: size * 0.58,
          fontWeight: FontWeight.w900,
          color: AfriqColors.goldLight,
          height: 1,
        ),
      ),
    );

    if (!showWordmark) return mark;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        mark,
        SizedBox(width: size * 0.32),
        Text(
          'AFRIQ',
          style: TextStyle(
            fontSize: size * 0.6,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.5,
            color: isDark ? Colors.white : AfriqColors.purpleDark,
          ),
        ),
      ],
    );
  }
}
