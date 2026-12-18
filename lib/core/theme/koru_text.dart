// FontVariation is also exported by the Flutter framework; importing it from
// dart:ui directly keeps this file independent of that re-export.
// ignore: unnecessary_import
import 'dart:ui' show FontVariation;

import 'package:flutter/material.dart';

/// Font families declared in pubspec.yaml (variable fonts, OFL licensed).
abstract final class KoruFonts {
  /// Headings, labels, buttons, tab names.
  static const display = 'BricolageGrotesque';

  /// Body text; designed for long-form reading.
  static const body = 'Literata';
}

const Map<int, FontWeight> _weights = {
  100: FontWeight.w100,
  200: FontWeight.w200,
  300: FontWeight.w300,
  400: FontWeight.w400,
  500: FontWeight.w500,
  600: FontWeight.w600,
  700: FontWeight.w700,
  800: FontWeight.w800,
  900: FontWeight.w900,
};

/// Variable fonts ignore [FontWeight] on some platforms, so the weight and
/// the optical size are also set as font variations.
List<FontVariation> koruVariations(String family, double size, int weight) {
  final opsz = family == KoruFonts.display
      ? size.clamp(12.0, 96.0)
      : size.clamp(7.0, 72.0);
  return [
    FontVariation('wght', weight.toDouble()),
    FontVariation('opsz', opsz.toDouble()),
  ];
}

TextStyle koruStyle(
  String family,
  double size,
  int weight, {
  double height = 1.45,
  double letterSpacing = 0,
  Color? color,
}) {
  return TextStyle(
    fontFamily: family,
    fontSize: size,
    fontWeight: _weights[weight] ?? FontWeight.w400,
    fontVariations: koruVariations(family, size, weight),
    height: height,
    letterSpacing: letterSpacing,
    color: color,
  );
}

/// Same style with another weight (keeps the variations in step).
TextStyle koruWeight(TextStyle style, int weight) {
  final family = style.fontFamily ?? KoruFonts.body;
  final size = style.fontSize ?? 14;
  return style.copyWith(
    fontWeight: _weights[weight] ?? FontWeight.w400,
    fontVariations: koruVariations(family, size, weight),
  );
}

/// Type scale from the design justification: display 32–36, title 16–21,
/// body 14–15, label 12–13; headings 1.1–1.25 line height, body 1.45–1.5.
TextTheme koruTextTheme({required Color text, required Color muted}) {
  const d = KoruFonts.display;
  const b = KoruFonts.body;
  final theme = TextTheme(
    displayLarge: koruStyle(d, 36, 700, height: 1.1),
    displayMedium: koruStyle(d, 32, 700, height: 1.1),
    displaySmall: koruStyle(d, 28, 700, height: 1.12),
    headlineMedium: koruStyle(d, 24, 700, height: 1.15),
    headlineSmall: koruStyle(d, 21, 700, height: 1.2),
    titleLarge: koruStyle(d, 21, 700, height: 1.2),
    titleMedium: koruStyle(d, 17, 700, height: 1.25),
    titleSmall: koruStyle(d, 15, 600, height: 1.3),
    bodyLarge: koruStyle(b, 15, 400, height: 1.5),
    bodyMedium: koruStyle(b, 14, 400, height: 1.45),
    bodySmall: koruStyle(b, 13, 400, height: 1.4),
    labelLarge: koruStyle(d, 15, 600, height: 1.2),
    labelMedium: koruStyle(d, 13, 600, height: 1.2),
    labelSmall: koruStyle(d, 12, 700, height: 1.2, letterSpacing: 0.4),
  ).apply(bodyColor: text, displayColor: text);
  return theme.copyWith(bodySmall: theme.bodySmall?.copyWith(color: muted));
}

/// Upper case that respects Turkish dotted and dotless i
/// ("Buluşma tarihi" -> "BULUŞMA TARİHİ"); Dart's toUpperCase is not
/// locale aware.
String trUpper(String s) =>
    s.replaceAll('i', 'İ').replaceAll('ı', 'I').toUpperCase();

/// First letter in upper case: "sen" -> "Sen", "ilk" -> "İlk".
String trCapitalize(String s) =>
    s.isEmpty ? s : trUpper(s.substring(0, 1)) + s.substring(1);
