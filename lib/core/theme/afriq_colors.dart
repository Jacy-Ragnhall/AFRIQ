import 'package:flutter/material.dart';

/// AFRIQ brand palette.
///
/// The brand is white-first: large calm white surfaces, deep purple for
/// structure and navigation, gold reserved for progress, streaks and the
/// single most important action on a screen.
///
/// Change the values here and the whole app follows â€” nothing else in the
/// codebase hardcodes a brand colour.
abstract final class AfriqColors {
  // --- Purple ramp -----------------------------------------------------
  /// Primary brand colour. Passes AA for white text at normal sizes.
  static const Color purple = Color(0xFF4A1D6A);
  static const Color purpleDark = Color(0xFF2E0F45);
  static const Color purpleMid = Color(0xFF6B3D91);
  static const Color purpleSoft = Color(0xFFEDE5F4);

  // --- Gold ramp -------------------------------------------------------
  /// Accent fills, progress bars, streak badges. Not safe for small text
  /// on white â€” use [goldInk] when gold has to be legible as text.
  static const Color gold = Color(0xFFD4A017);
  static const Color goldLight = Color(0xFFF0C75E);
  static const Color goldSoft = Color(0xFFFDF4DF);

  /// Darkened gold that clears AA on white for text and icons.
  static const Color goldInk = Color(0xFF8A6800);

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

  // --- Brand gradients -------------------------------------------------
  // Gradients are how purple and gold meet without fighting: purple carries
  // the surface, gold enters as a warm edge rather than a competing block.

  /// Deep purple field for hero headers and the flashcard face.
  static const LinearGradient purpleField = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF5A2480), purple, purpleDark],
    stops: [0, 0.55, 1],
  );

  /// Gold used as a highlight sweep, for progress and celebratory moments.
  static const LinearGradient goldSweep = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [Color(0xFFE8B93A), gold, Color(0xFFB8860B)],
  );

  /// The answer face of a flashcard: warm, clearly distinct from the
  /// question face, so a glance tells you which side you are on.
  static const LinearGradient goldField = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFFFDF6), goldSoft, Color(0xFFF7E7BC)],
    stops: [0, 0.5, 1],
  );

  /// Barely-there purple wash for page backgrounds behind white cards.
  static const LinearGradient canvasWash = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFFF7F4FB), canvas],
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
