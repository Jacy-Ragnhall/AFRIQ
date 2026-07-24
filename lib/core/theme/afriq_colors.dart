import 'package:flutter/material.dart';

/// Theme-aware equivalents of the fixed brand neutrals.
///
/// The constants in [AfriqColors] are light-mode values. They are right when
/// the background is fixed — white type on the purple gradient stays white in
/// any theme — but wrong for anything sitting on a surface that follows the
/// theme, where dark ink on a dark surface is unreadable. These resolve
/// against the active [ColorScheme] instead.
extension AfriqSemanticColors on BuildContext {
  ColorScheme get _scheme => Theme.of(this).colorScheme;

  /// Card and sheet backgrounds. White in light, near-black in dark.
  Color get surfaceColor => _scheme.surface;

  /// Primary body and heading text.
  Color get inkColor => _scheme.onSurface;

  /// Secondary and supporting text.
  Color get inkMutedColor => _scheme.onSurfaceVariant;
}

/// AFRIQ brand palette.
///
/// The brand is white-first: large calm white surfaces, deep purple for
/// structure and navigation, gold reserved for progress, streaks and the
/// single most important action on a screen.
///
/// Change the values here and the whole app follows — nothing else in the
/// codebase hardcodes a brand colour.
abstract final class AfriqColors {
  // --- Purple ramp -----------------------------------------------------
  /// Primary brand colour, sampled from the shield in the AFRIQ logo.
  /// Contrast on white is 10.6:1, clearing AA and AAA for text.
  static const Color purple = Color(0xFF402572);
  static const Color purpleDark = Color(0xFF2A1750);
  static const Color purpleMid = Color(0xFF5F3E96);
  static const Color purpleSoft = Color(0xFFEDE7F6);

  // --- Gold ramp -------------------------------------------------------
  /// Accent fills, progress bars and badges, sampled from the shield rays.
  /// Not safe for small text on white — use [goldInk] when gold has to be
  /// legible as type.
  static const Color gold = Color(0xFFCEA549);
  static const Color goldLight = Color(0xFFE3C378);
  static const Color goldSoft = Color(0xFFFBF3E1);

  /// Darkened gold that clears AA on white for text and icons.
  static const Color goldInk = Color(0xFF7A5A12);

  // --- Neutrals --------------------------------------------------------
  static const Color white = Color(0xFFFFFFFF);
  static const Color canvas = Color(0xFFFAFAFC);
  static const Color ink = Color(0xFF1A1523);
  static const Color inkMuted = Color(0xFF6B6577);
  static const Color hairline = Color(0xFFE8E6EE);

  // --- Dark mode neutrals ---------------------------------------------
  static const Color darkCanvas = Color(0xFF141019);
  static const Color darkSurface = Color(0xFF1E1826);
  static const Color darkHairline = Color(0xFF322A3D);

  // --- Semantic --------------------------------------------------------
  static const Color success = Color(0xFF1E7A4C);
  static const Color successSoft = Color(0xFFDCF2E5);
  static const Color successInk = Color(0xFF14532D);
  static const Color warning = Color(0xFFB45309);
  static const Color danger = Color(0xFFB3261E);

  // --- Semantic, theme-aware colours ------------------------------------
  //
  // [ink], [inkMuted] and [canvas] above are the LIGHT values and are still
  // correct wherever the surface behind them is fixed — white text on the
  // purple gradient, for instance. Anywhere the surface follows the theme,
  // use the context accessors below instead, or the text turns dark-on-dark.

  // --- Brand gradients -------------------------------------------------
  // Gradients are how purple and gold meet without fighting: purple carries
  // the surface, gold enters as a warm edge rather than a competing block.

  /// Deep purple field for hero headers and the flashcard face.
  static const LinearGradient purpleField = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF503087), purple, purpleDark],
    stops: [0, 0.55, 1],
  );

  /// Gold used as a highlight sweep, for progress and celebratory moments.
  static const LinearGradient goldSweep = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [Color(0xFFDDB964), gold, Color(0xFFA8842F)],
  );

  /// The answer face of a flashcard: warm, clearly distinct from the
  /// question face, so a glance tells you which side you are on.
  static const LinearGradient goldField = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFFFDF7), goldSoft, Color(0xFFF3E3BE)],
    stops: [0, 0.5, 1],
  );

  /// Barely-there purple wash for page backgrounds behind white cards.
  static const LinearGradient canvasWash = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFFF6F3FB), canvas],
  );

  // --- Elevation -------------------------------------------------------
  // Shadows are tinted purple rather than black: a neutral shadow over a
  // purple-washed background reads as dirty grey.

  /// Resting shadow for cards.
  static const List<BoxShadow> softShadow = [
    BoxShadow(
      color: Color(0x14432063),
      blurRadius: 16,
      offset: Offset(0, 4),
    ),
  ];

  /// Lifted shadow for the active flashcard.
  static const List<BoxShadow> liftedShadow = [
    BoxShadow(
      color: Color(0x2E3A1A57),
      blurRadius: 28,
      offset: Offset(0, 12),
      spreadRadius: -4,
    ),
    BoxShadow(
      color: Color(0x14432063),
      blurRadius: 8,
      offset: Offset(0, 2),
    ),
  ];

  /// Warm shadow for gold surfaces, so the answer face does not look grey.
  static const List<BoxShadow> goldShadow = [
    BoxShadow(
      color: Color(0x33A67C0F),
      blurRadius: 28,
      offset: Offset(0, 12),
      spreadRadius: -4,
    ),
  ];
}
