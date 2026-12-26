import 'package:material_ui/material_ui.dart';
import 'package:evangelizae_domain/evangelizae_domain.dart';

import 'chapel_tokens.dart';

/// Central reduce-motion duration helper (Item 6.7): returns [Duration.zero]
/// whenever OS reduce-motion (`MediaQuery.disableAnimationsOf`) is enabled.
Duration chapelMotion(BuildContext context, int milliseconds) =>
    MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : Duration(milliseconds: milliseconds);

/// The "modern chapel" Material 3 re-skin. No visible Material defaults:
/// every component carries the chapel tokens (MOBILE_PORT_GUIDE.md §6).
class AppTheme {
  const AppTheme._();

  /// The single allowed easing: calm, decisive, no bounce (§6.5).
  static const sacredCurve = Cubic(0.22, 1, 0.36, 1);

  /// Buttons are full pills, min height 3.35rem ≈ 54 dp (§6.3).
  static const _buttonMinHeight = 54.0;

  static ThemeData light([LiturgicalSeason? season]) => _theme(
        Brightness.light,
        season == null ? ChapelTokens.light : ChapelTokens.light.withSeason(season, Brightness.light),
      );

  static ThemeData dark([LiturgicalSeason? season]) => _theme(
        Brightness.dark,
        season == null ? ChapelTokens.dark : ChapelTokens.dark.withSeason(season, Brightness.dark),
      );

  static ThemeData _theme(Brightness brightness, ChapelTokens tokens) {
    final isDark = brightness == Brightness.dark;
    final colorScheme = ColorScheme(
      brightness: brightness,
      // Surfaces and text follow the chapel paper/ink tokens directly —
      // no seed generation, no Material palette.
      primary: isDark ? const Color(0xFF812638) : tokens.oxblood,
      onPrimary: isDark ? const Color(0xFFFFFAF0) : const Color(0xFFFFFAF0),
      primaryContainer: tokens.chapelSoft,
      onPrimaryContainer: isDark ? tokens.brassPale : tokens.paperRaised,
      secondary: tokens.brass,
      onSecondary: isDark ? tokens.chapel : tokens.paperRaised,
      secondaryContainer: tokens.paperDeep,
      onSecondaryContainer: tokens.ink,
      tertiary: tokens.seasonAccent,
      onTertiary: tokens.onSeasonAccent,
      error: tokens.danger,
      onError: isDark ? tokens.chapel : const Color(0xFFFFFAF0),
      surface: tokens.paper,
      onSurface: tokens.ink,
      surfaceContainerLowest: tokens.paper,
      surfaceContainerLow: tokens.paperRaised,
      surfaceContainer: tokens.paperRaised,
      surfaceContainerHigh: tokens.paperDeep,
      surfaceContainerHighest: tokens.paperDeep,
      onSurfaceVariant: tokens.mutedInk,
      outlineVariant: tokens.rule,
      outline: tokens.mutedInk,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: tokens.paper,
      extensions: [tokens],
      fontFamily: 'Source Sans 3',
      textTheme: _textTheme(brightness, tokens),
      pageTransitionsTheme: PageTransitionsTheme(
        builders: {
          TargetPlatform.android: PredictiveBackPageTransitionsBuilder(
            fallbackColor: tokens.paper,
          ),
          TargetPlatform.iOS: FadeForwardsPageTransitionsBuilder(
            backgroundColor: tokens.paper,
          ),
          TargetPlatform.macOS: FadeForwardsPageTransitionsBuilder(
            backgroundColor: tokens.paper,
          ),
          TargetPlatform.linux: FadeForwardsPageTransitionsBuilder(
            backgroundColor: tokens.paper,
          ),
          TargetPlatform.windows: FadeForwardsPageTransitionsBuilder(
            backgroundColor: tokens.paper,
          ),
          TargetPlatform.fuchsia: FadeForwardsPageTransitionsBuilder(
            backgroundColor: tokens.paper,
          ),
        },
      ),
      appBarTheme: AppBarTheme(
        centerTitle: false,
        backgroundColor: tokens.paper,
        foregroundColor: tokens.ink,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: TextStyle(
          fontFamily: 'Source Serif 4',
          fontSize: 22,
          fontWeight: FontWeight.w600,
          color: tokens.ink,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: tokens.paper,
        surfaceTintColor: Colors.transparent,
        indicatorColor: tokens.paperDeep,
        elevation: 0,
        height: 68,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            fontSize: 12,
            fontWeight: states.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w500,
            color: states.contains(WidgetState.selected) ? tokens.ink : tokens.mutedInk,
          ),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            size: 24,
            color: states.contains(WidgetState.selected) ? tokens.oxblood : tokens.mutedInk,
          ),
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: tokens.paperRaised,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(21.6), // 1.35rem (§6.3)
          side: BorderSide(color: tokens.rule),
        ),
      ),
      dividerTheme: DividerThemeData(color: tokens.rule, thickness: 1, space: 1),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, _buttonMinHeight),
          textStyle: const TextStyle(
            fontFamily: 'Source Sans 3',
            fontWeight: FontWeight.w700,
            fontSize: 16,
            height: 1.2,
          ),
          shape: const StadiumBorder(),
          elevation: 0,
        ).copyWith(
          // Tactile depth: a hard oxblood offset that collapses on press —
          // a physical, reverent press, not a glow (§6.3).
          shadowColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.pressed) ? Colors.transparent : tokens.oxbloodDeep,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: tokens.oxblood,
          textStyle: const TextStyle(
            fontFamily: 'Source Sans 3',
            fontWeight: FontWeight.w700,
            fontSize: 15,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: tokens.ink,
          minimumSize: const Size(64, _buttonMinHeight),
          textStyle: const TextStyle(
            fontFamily: 'Source Sans 3',
            fontWeight: FontWeight.w700,
            fontSize: 15,
          ),
          shape: const StadiumBorder(),
          side: BorderSide(color: tokens.rule),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: tokens.paperDeep,
        selectedColor: const Color(0xFF812638),
        disabledColor: tokens.paperDeep,
        checkmarkColor: const Color(0xFFFFFAF0),
        side: BorderSide(color: tokens.rule),
        labelStyle: TextStyle(color: tokens.ink, fontSize: 13, fontWeight: FontWeight.w600),
        secondaryLabelStyle: const TextStyle(
          color: Color(0xFFFFFAF0),
          fontSize: 13,
          fontWeight: FontWeight.w700,
        ),
        shape: const StadiumBorder(),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.selected)
                ? const Color(0xFF812638)
                : tokens.paperRaised,
          ),
          foregroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.selected)
                ? const Color(0xFFFFFAF0)
                : tokens.ink,
          ),
          side: WidgetStateProperty.resolveWith(
            (states) => BorderSide(
              color: states.contains(WidgetState.selected)
                  ? const Color(0xFF812638)
                  : tokens.rule,
            ),
          ),
          textStyle: const WidgetStatePropertyAll(
            TextStyle(
              fontFamily: 'Source Sans 3',
              fontWeight: FontWeight.w700,
              fontSize: 14,
            ),
          ),
          minimumSize: const WidgetStatePropertyAll(Size(48, 48)),
        ),
      ),
      badgeTheme: BadgeThemeData(
        backgroundColor: tokens.seasonAccent,
        textColor: tokens.onSeasonAccent,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? const Color(0xFFFFFAF0)
              : tokens.mutedInk,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? const Color(0xFF812638)
              : tokens.paperDeep,
        ),
        trackOutlineColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? const Color(0xFF812638)
              : tokens.rule,
        ),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: tokens.mutedInk,
        textColor: tokens.ink,
      ),
      expansionTileTheme: ExpansionTileThemeData(
        iconColor: tokens.mutedInk,
        collapsedIconColor: tokens.mutedInk,
        textColor: tokens.ink,
        collapsedTextColor: tokens.ink,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: tokens.chapel,
        contentTextStyle: TextStyle(color: isDark ? tokens.ink : const Color(0xFFF6EFE2)),
        behavior: SnackBarBehavior.floating,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(5.6), // 0.35rem
          side: BorderSide(color: isDark ? tokens.chapelSoft : tokens.chapelSoft),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: tokens.paperRaised,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(21.6),
          side: BorderSide(color: tokens.rule),
        ),
        titleTextStyle: TextStyle(
          fontFamily: 'Source Serif 4',
          fontSize: 21,
          fontWeight: FontWeight.w600,
          color: tokens.ink,
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: tokens.oxblood, linearTrackColor: tokens.paperDeep),
    );
  }

  /// Serif display voice for titles and prayer text; the UI sans carries
  /// body, controls, and labels (§6.2).
  static TextTheme _textTheme(Brightness brightness, ChapelTokens tokens) {
    final base = Typography.material2021().englishLike.apply(fontFamily: 'Source Sans 3');
    return TextTheme(
      displayLarge: base.displayLarge!.copyWith(
        fontFamily: 'Source Serif 4',
        // ~590 on the variable font's wght axis (§6.2 display reference).
        fontWeight: const FontWeight(590),
        letterSpacing: -1.34, // -0.056em at display scale
        height: 0.91,
        color: tokens.ink,
      ),
      displayMedium: base.displayMedium!.copyWith(
        fontFamily: 'Source Serif 4',
        fontWeight: const FontWeight(590),
        letterSpacing: -1.0,
        height: 0.95,
        color: tokens.ink,
      ),
      headlineMedium: base.headlineMedium!.copyWith(
        fontFamily: 'Source Serif 4',
        fontWeight: FontWeight.w600,
        height: 1.05,
        color: tokens.ink,
      ),
      titleLarge: base.titleLarge!.copyWith(
        fontFamily: 'Source Serif 4',
        fontWeight: FontWeight.w600,
        color: tokens.ink,
      ),
      titleMedium: base.titleMedium!.copyWith(fontWeight: FontWeight.w600, color: tokens.ink),
      bodyLarge: base.bodyLarge!.copyWith(height: 1.6, color: tokens.ink),
      bodyMedium: base.bodyMedium!.copyWith(height: 1.6, color: tokens.ink),
      bodySmall: base.bodySmall!.copyWith(height: 1.5, color: tokens.mutedInk),
      labelLarge: base.labelLarge!.copyWith(fontWeight: FontWeight.w700, color: tokens.ink),
      labelSmall: base.labelSmall!.copyWith(
        fontWeight: FontWeight.w800,
        letterSpacing: 3.04, // 0.19em eyebrow (§6.2)
        color: tokens.mutedInk,
      ),
    );
  }
}
