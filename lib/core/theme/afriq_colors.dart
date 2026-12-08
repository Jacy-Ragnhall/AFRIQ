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
  // Stand in for the light neutrals under dark mode; the theme wires them
  // into the ColorScheme, and the context accessors above hide the switch.
  static const Color darkCanvas = Color(0xFF141019);
  static const Color darkSurface = Color(0xFF1E1826);
  static const Color darkHairline = Color(0xFF322A3D);

  // --- Semantic --------------------------------------------------------
  // The success set follows the gold pattern: a base for icons/text, a soft
  // tint to sit behind it, and a darker "ink" that stays legible as type.
  static const Color success = Color(0xFF1E7A4C);
  static const Color successSoft = Color(0xFFDCF2E5);
  static const Color successInk = Color(0xFF14532D);
  static const Color warning = Color(0xFFB45309);
  static const Color danger = Color(0xFFB3261E);

  // --- A note on theme-aware colours ------------------------------------
  //
  // [ink], [inkMuted] and [canvas] above are the LIGHT values and are still
  // correct wherever the surface behind them is fixed — white text on the
  // purple gradient, for instance. Anywhere the surface follows the theme,
  // use the context accessors at the top of this file instead, or the text
  // turns dark-on-dark.

  // --- Brand fills -----------------------------------------------------
  // Deliberately FLAT: the app uses plain, solid colour with no gradients, for
  // a cleaner, less "designed" look. These are kept typed as LinearGradient —
  // each a single flat colour — only so the many call sites that pass them to a
  // BoxDecoration's `gradient` need no change.

  /// Deep purple fill for hero headers and the flashcard face.
  static const LinearGradient purpleField = LinearGradient(
    colors: [purple, purple],
  );

  /// Solid gold fill, for progress and celebratory moments.
  static const LinearGradient goldSweep = LinearGradient(
    colors: [gold, gold],
  );

  /// The answer face of a flashcard: a flat warm cream, clearly distinct from
  /// the purple question face.
  static const LinearGradient goldField = LinearGradient(
    colors: [goldSoft, goldSoft],
  );

  /// Flat page background behind the white cards.
  static const LinearGradient canvasWash = LinearGradient(
    colors: [canvas, canvas],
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
