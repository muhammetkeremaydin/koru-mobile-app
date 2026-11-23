import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koru/core/theme/koru_colors.dart';
import 'package:koru/core/theme/koru_text.dart';
import 'package:koru/core/theme/koru_theme.dart';

/// WCAG 2.x contrast ratio between two colours.
double contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final hi = la > lb ? la : lb;
  final lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  for (final (name, c) in [
    ('light', KoruColors.light),
    ('dark', KoruColors.dark),
  ]) {
    group('$name palette', () {
      test('text pairs reach 4.5:1 (WCAG AA)', () {
        final pairs = <String, (Color, Color)>{
          'text / paper': (c.text, c.paper),
          'text / surface': (c.text, c.surface),
          'text / alt': (c.text, c.alt),
          'muted / paper': (c.muted, c.paper),
          'muted / surface': (c.muted, c.surface),
          'muted / alt': (c.muted, c.alt),
          'onPrimary / primary': (c.onPrimary, c.primary),
          'onHighlight / highlight': (c.onHighlight, c.highlight),
          'accentText / paper': (c.accentText, c.paper),
          'accentText / surface': (c.accentText, c.surface),
          'danger / surface': (c.danger, c.surface),
          'onInverse / inverse': (c.onInverse, c.inverse),
        };
        pairs.forEach((label, pair) {
          expect(contrast(pair.$1, pair.$2), greaterThanOrEqualTo(4.5),
              reason: '$name $label');
        });
      });

      test('controls and outlines reach 3:1', () {
        expect(contrast(c.primary, c.paper), greaterThanOrEqualTo(3));
        expect(contrast(c.ink, c.surface), greaterThanOrEqualTo(3));
      });
    });
  }

  test('both themes carry the palette', () {
    for (final (brightness, palette) in [
      (Brightness.light, KoruColors.light),
      (Brightness.dark, KoruColors.dark),
    ]) {
      final theme = buildKoruTheme(brightness);
      expect(theme.brightness, brightness);
      expect(theme.extension<KoruColors>(), palette);
      expect(theme.scaffoldBackgroundColor, palette.paper);
      expect(theme.colorScheme.primary, palette.primary);
      expect(theme.textTheme.bodyLarge?.fontFamily, KoruFonts.body);
      expect(theme.textTheme.titleLarge?.fontFamily, KoruFonts.display);
    }
  });

  test('lerp between palettes reaches the end values', () {
    final mid = KoruColors.light.lerp(KoruColors.dark, 1);
    expect(mid.paper, KoruColors.dark.paper);
    expect(KoruColors.light.copyWith(primary: Colors.red).primary, Colors.red);
  });

  test('trUpper keeps Turkish i forms', () {
    expect(trUpper('Sıradaki buluşma'), 'SIRADAKİ BULUŞMA');
    expect(trUpper('Okuduklarım'), 'OKUDUKLARIM');
  });
}
