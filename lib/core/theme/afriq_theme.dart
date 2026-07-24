import 'package:flutter/material.dart';

import 'afriq_colors.dart';

/// Builds the AFRIQ [ThemeData] for light and dark mode.
///
/// Deliberately uses the platform default font rather than a downloaded one:
/// students on metered Cameroonian mobile data should never pay to render
/// text, and a runtime font fetch would break the offline-first guarantee.
abstract final class AfriqTheme {
  static ThemeData get light => _build(Brightness.light);
  static ThemeData get dark => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final isLight = brightness == Brightness.light;

    final scheme = isLight
        ? const ColorScheme.light(
            primary: AfriqColors.purple,
            onPrimary: AfriqColors.white,
            primaryContainer: AfriqColors.purpleSoft,
            onPrimaryContainer: AfriqColors.purpleDark,
            secondary: AfriqColors.goldInk,
            onSecondary: AfriqColors.white,
            secondaryContainer: AfriqColors.goldSoft,
            onSecondaryContainer: Color(0xFF4A3800),
            tertiary: AfriqColors.purpleMid,
            onTertiary: AfriqColors.white,
            surface: AfriqColors.white,
            onSurface: AfriqColors.ink,
            surfaceContainerLowest: AfriqColors.white,
            surfaceContainerLow: AfriqColors.canvas,
            surfaceContainer: Color(0xFFF4F3F7),
            surfaceContainerHigh: Color(0xFFEEEDF3),
            surfaceContainerHighest: Color(0xFFE9E7EF),
            onSurfaceVariant: AfriqColors.inkMuted,
            outline: Color(0xFFCFCAD9),
            outlineVariant: AfriqColors.hairline,
            error: AfriqColors.danger,
            onError: AfriqColors.white,
          )
        : const ColorScheme.dark(
            primary: Color(0xFFC9A9E6),
            onPrimary: AfriqColors.purpleDark,
            primaryContainer: Color(0xFF3D1857),
            onPrimaryContainer: Color(0xFFEBDCF7),
            secondary: AfriqColors.goldLight,
            onSecondary: Color(0xFF3A2C00),
            secondaryContainer: Color(0xFF5C4600),
            onSecondaryContainer: Color(0xFFFBE7B4),
            tertiary: Color(0xFFB79AD4),
            onTertiary: AfriqColors.purpleDark,
            // Deliberately one step lighter than scaffoldBackgroundColor.
            // When surface matches the canvas, every card — Material's and the
            // hand-rolled ones — becomes invisible against the background.
            surface: AfriqColors.darkSurface,
            onSurface: Color(0xFFEDE9F2),
            surfaceContainerLowest: Color(0xFF0F0C14),
            surfaceContainerLow: AfriqColors.darkSurface,
            surfaceContainer: Color(0xFF241D2E),
            surfaceContainerHigh: Color(0xFF2C2437),
            surfaceContainerHighest: Color(0xFF352C42),
            onSurfaceVariant: Color(0xFFB6AEC4),
            outline: Color(0xFF6F6680),
            outlineVariant: AfriqColors.darkHairline,
            error: Color(0xFFF2B8B5),
            onError: Color(0xFF601410),
          );

    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: isLight ? AfriqColors.canvas : AfriqColors.darkCanvas,
      splashFactory: InkSparkle.splashFactory,
    );

    return base.copyWith(
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        titleTextStyle: base.textTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w700,
          color: scheme.onSurface,
          letterSpacing: -0.2,
        ),
      ),
      // Cards float on a soft purple-tinted shadow rather than sitting inside
      // a hairline box. A neutral black shadow over the app's purple-washed
      // backgrounds reads as dirty grey, so the shadow is tinted to match.
      cardTheme: CardThemeData(
        elevation: isLight ? 3 : 0,
        color: scheme.surface,
        shadowColor: const Color(0x33432063),
        surfaceTintColor: Colors.transparent,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          // Dark mode has no usable shadow, so the border returns there to
          // keep cards separated from the background.
          side: isLight
              ? BorderSide.none
              : BorderSide(color: scheme.outlineVariant),
        ),
      ),
      // Primary buttons are solid brand purple with white text, carrying a
      // soft purple shadow so they lift off the white page rather than sitting
      // flat on it.
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 54),
          backgroundColor: isLight ? AfriqColors.purple : scheme.primary,
          foregroundColor: isLight ? Colors.white : scheme.onPrimary,
          disabledBackgroundColor: isLight
              ? AfriqColors.purple.withValues(alpha: 0.32)
              : null,
          disabledForegroundColor:
              isLight ? Colors.white.withValues(alpha: 0.9) : null,
          elevation: isLight ? 2 : 0,
          shadowColor: const Color(0x59402572),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 15,
            letterSpacing: 0.1,
          ),
        ),
      ),
      // Secondary buttons are purple-outlined rather than grey, so the pair
      // reads as one family.
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 54),
          foregroundColor: isLight ? AfriqColors.purple : scheme.primary,
          side: BorderSide(
            color: isLight
                ? AfriqColors.purple.withValues(alpha: 0.35)
                : scheme.outline,
            width: 1.5,
          ),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: isLight ? AfriqColors.purple : scheme.primary,
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      // The one place gold leads: the floating action button. It is the single
      // most important action on a screen, and gold on white is the brand's
      // strongest signal — with dark ink on it, since gold cannot carry white
      // text legibly.
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: isLight ? AfriqColors.gold : AfriqColors.goldLight,
        foregroundColor: const Color(0xFF3A2A05),
        elevation: 4,
        focusElevation: 6,
        hoverElevation: 6,
        highlightElevation: 8,
        extendedTextStyle: const TextStyle(
          fontWeight: FontWeight.w800,
          fontSize: 14.5,
          letterSpacing: 0.1,
        ),
        shape: const StadiumBorder(),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isLight ? AfriqColors.white : AfriqColors.darkSurface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.primary, width: 2),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 68,
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        indicatorColor: isLight ? AfriqColors.purpleSoft : const Color(0xFF3D1857),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 11.5,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? scheme.primary : scheme.onSurfaceVariant,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            size: 24,
            color: selected
                ? (isLight ? AfriqColors.purple : scheme.primary)
                : scheme.onSurfaceVariant,
          );
        }),
      ),
      chipTheme: ChipThemeData(
        side: BorderSide(color: scheme.outlineVariant),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
        backgroundColor: scheme.surface,
        labelStyle: TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
          color: scheme.onSurfaceVariant,
        ),
      ),
      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant,
        thickness: 1,
        space: 1,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        showDragHandle: true,
      ),
      listTileTheme: const ListTileThemeData(
        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: scheme.primary,
        linearTrackColor: scheme.surfaceContainerHigh,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      textTheme: base.textTheme.copyWith(
        headlineSmall: base.textTheme.headlineSmall?.copyWith(
          fontWeight: FontWeight.w800,
          letterSpacing: -0.4,
        ),
        titleMedium: base.textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.w700,
          letterSpacing: -0.1,
        ),
        bodyMedium: base.textTheme.bodyMedium?.copyWith(height: 1.45),
      ),
    );
  }
}
