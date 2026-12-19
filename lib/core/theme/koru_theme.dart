import 'package:flutter/material.dart';

import 'koru_colors.dart';
import 'koru_text.dart';

/// Builds the light or dark Material 3 theme from the Notebook palette.
///
/// Only component themes whose API is stable across recent Flutter releases
/// are set here; app bar, cards and text fields get their look from the
/// widgets in `lib/core/widgets`.
ThemeData buildKoruTheme(Brightness brightness) {
  final c = brightness == Brightness.light ? KoruColors.light : KoruColors.dark;
  final textTheme = koruTextTheme(text: c.text, muted: c.muted);
  final scheme = ColorScheme(
    brightness: brightness,
    primary: c.primary,
    onPrimary: c.onPrimary,
    secondary: c.accent,
    onSecondary: c.onPrimary,
    tertiary: c.highlight,
    onTertiary: c.onHighlight,
    error: c.danger,
    onError: c.onPrimary,
    surface: c.surface,
    onSurface: c.text,
    onSurfaceVariant: c.muted,
    surfaceContainerHighest: c.alt,
    outline: c.border,
    outlineVariant: c.paperLine,
    inverseSurface: c.inverse,
    onInverseSurface: c.onInverse,
  );
  const shape = RoundedRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(4)),
  );
  final label = textTheme.labelLarge;

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: c.paper,
    fontFamily: KoruFonts.body,
    textTheme: textTheme,
    extensions: <ThemeExtension<dynamic>>[c],
    dividerTheme: DividerThemeData(color: c.border, thickness: 1, space: 1),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: c.primary,
        foregroundColor: c.onPrimary,
        minimumSize: const Size(64, 50),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        shape: shape,
        textStyle: label,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: c.ink,
        backgroundColor: c.surface,
        side: BorderSide(color: c.ink, width: 1.5),
        minimumSize: const Size(64, 50),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        shape: shape,
        textStyle: label,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: c.primary,
        minimumSize: const Size(48, 48),
        textStyle: label,
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: c.surface,
      indicatorColor: c.highlight,
      height: 72,
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return koruStyle(
          KoruFonts.display,
          13,
          selected ? 700 : 500,
          height: 1.2,
          color: selected ? c.text : c.muted,
        );
      }),
      iconTheme: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return IconThemeData(color: selected ? c.onHighlight : c.muted);
      }),
    ),
    // The same four tabs on the left side when the phone is sideways.
    navigationRailTheme: NavigationRailThemeData(
      backgroundColor: c.surface,
      indicatorColor: c.highlight,
      useIndicator: true,
      minWidth: 88,
      labelType: NavigationRailLabelType.all,
      groupAlignment: 0,
      selectedIconTheme: IconThemeData(color: c.onHighlight),
      unselectedIconTheme: IconThemeData(color: c.muted),
      selectedLabelTextStyle: koruStyle(
        KoruFonts.display,
        13,
        700,
        height: 1.2,
        color: c.text,
      ),
      unselectedLabelTextStyle: koruStyle(
        KoruFonts.display,
        13,
        500,
        height: 1.2,
        color: c.muted,
      ),
    ),
  );
}
