import 'package:flutter/material.dart';

/// Koru's "Notebook" palette as a [ThemeExtension].
///
/// Material's [ColorScheme] is filled from these values too, but widgets that
/// need a token Material has no slot for (paper lines, highlighter, ink)
/// read them with `KoruColors.of(context)`. Every text pair is checked for
/// WCAG contrast in `test/core/theme_test.dart`.
@immutable
class KoruColors extends ThemeExtension<KoruColors> {
  const KoruColors({
    required this.paper,
    required this.surface,
    required this.alt,
    required this.text,
    required this.muted,
    required this.border,
    required this.primary,
    required this.onPrimary,
    required this.accent,
    required this.accentText,
    required this.highlight,
    required this.onHighlight,
    required this.marginRule,
    required this.ink,
    required this.inverse,
    required this.onInverse,
    required this.paperLine,
    required this.cover,
    required this.coverEdge,
    required this.danger,
  });

  /// Page background, the notebook paper.
  final Color paper;

  /// Cards, sheets, app bar, text fields.
  final Color surface;

  /// Quiet fill: chips at rest, progress tracks.
  final Color alt;

  /// Body text.
  final Color text;

  /// Secondary text. Darker than the mockups in light mode so it passes 4.5:1 on every fill.
  final Color muted;

  /// Hairlines and resting outlines (decorative, not for text).
  final Color border;

  /// "Do something": filled buttons, links, progress.
  final Color primary;

  /// Text and icons on primary.
  final Color onPrimary;

  /// Coral for marks and stars (decoration).
  final Color accent;

  /// Coral when it is text (ratings), dark enough for 4.5:1.
  final Color accentText;

  /// "You are here": selected tab, chosen option, highlighter labels.
  final Color highlight;

  /// Text and icons on highlight.
  final Color onHighlight;

  /// The red margin line of the paper.
  final Color marginRule;

  /// Strong outlines and section rules.
  final Color ink;

  /// Inverted panels, snack bars.
  final Color inverse;

  /// Text on inverse.
  final Color onInverse;

  /// Ruled lines of the paper.
  final Color paperLine;

  /// Placeholder book cover.
  final Color cover;

  /// Placeholder cover border and star.
  final Color coverEdge;

  /// Errors and destructive actions.
  final Color danger;

  static const light = KoruColors(
    paper: Color(0xFFF9F7F0),
    surface: Color(0xFFFFFDF7),
    alt: Color(0xFFEEF1EC),
    text: Color(0xFF172D45),
    muted: Color(0xFF5D6C7F),
    border: Color(0xFFB9C7D4),
    primary: Color(0xFF1F5874),
    onPrimary: Color(0xFFFFFFFF),
    accent: Color(0xFFEC543F),
    accentText: Color(0xFFBD3F2C),
    highlight: Color(0xFFFFE16B),
    onHighlight: Color(0xFF172D45),
    marginRule: Color(0xFFE5A39A),
    ink: Color(0xFF172D45),
    inverse: Color(0xFF122A3D),
    onInverse: Color(0xFFF8F5E9),
    paperLine: Color(0xFFE6E9E6),
    cover: Color(0xFF23525B),
    coverEdge: Color(0xFFC9A15F),
    danger: Color(0xFFB5433A),
  );

  static const dark = KoruColors(
    paper: Color(0xFF15130F),
    surface: Color(0xFF211E18),
    alt: Color(0xFF2D2922),
    text: Color(0xFFE9E5DE),
    muted: Color(0xFFB8B0A5),
    border: Color(0xFF3B3730),
    primary: Color(0xFF79ADBD),
    onPrimary: Color(0xFF15130F),
    accent: Color(0xFFD17F73),
    accentText: Color(0xFFD17F73),
    highlight: Color(0xFFD8C168),
    onHighlight: Color(0xFF15130F),
    marginRule: Color(0xFF8A5A52),
    ink: Color(0xFFE9E5DE),
    inverse: Color(0xFF171510),
    onInverse: Color(0xFFE9E5DE),
    paperLine: Color(0xFF221F19),
    cover: Color(0xFF2D2922),
    coverEdge: Color(0xFFD8C168),
    danger: Color(0xFFD17F73),
  );

  static KoruColors of(BuildContext context) =>
      Theme.of(context).extension<KoruColors>() ?? light;

  @override
  KoruColors copyWith({
    Color? paper,
    Color? surface,
    Color? alt,
    Color? text,
    Color? muted,
    Color? border,
    Color? primary,
    Color? onPrimary,
    Color? accent,
    Color? accentText,
    Color? highlight,
    Color? onHighlight,
    Color? marginRule,
    Color? ink,
    Color? inverse,
    Color? onInverse,
    Color? paperLine,
    Color? cover,
    Color? coverEdge,
    Color? danger,
  }) {
    return KoruColors(
      paper: paper ?? this.paper,
      surface: surface ?? this.surface,
      alt: alt ?? this.alt,
      text: text ?? this.text,
      muted: muted ?? this.muted,
      border: border ?? this.border,
      primary: primary ?? this.primary,
      onPrimary: onPrimary ?? this.onPrimary,
      accent: accent ?? this.accent,
      accentText: accentText ?? this.accentText,
      highlight: highlight ?? this.highlight,
      onHighlight: onHighlight ?? this.onHighlight,
      marginRule: marginRule ?? this.marginRule,
      ink: ink ?? this.ink,
      inverse: inverse ?? this.inverse,
      onInverse: onInverse ?? this.onInverse,
      paperLine: paperLine ?? this.paperLine,
      cover: cover ?? this.cover,
      coverEdge: coverEdge ?? this.coverEdge,
      danger: danger ?? this.danger,
    );
  }

  @override
  KoruColors lerp(covariant ThemeExtension<KoruColors>? other, double t) {
    if (other is! KoruColors) return this;
    return KoruColors(
      paper: Color.lerp(paper, other.paper, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      alt: Color.lerp(alt, other.alt, t)!,
      text: Color.lerp(text, other.text, t)!,
      muted: Color.lerp(muted, other.muted, t)!,
      border: Color.lerp(border, other.border, t)!,
      primary: Color.lerp(primary, other.primary, t)!,
      onPrimary: Color.lerp(onPrimary, other.onPrimary, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      accentText: Color.lerp(accentText, other.accentText, t)!,
      highlight: Color.lerp(highlight, other.highlight, t)!,
      onHighlight: Color.lerp(onHighlight, other.onHighlight, t)!,
      marginRule: Color.lerp(marginRule, other.marginRule, t)!,
      ink: Color.lerp(ink, other.ink, t)!,
      inverse: Color.lerp(inverse, other.inverse, t)!,
      onInverse: Color.lerp(onInverse, other.onInverse, t)!,
      paperLine: Color.lerp(paperLine, other.paperLine, t)!,
      cover: Color.lerp(cover, other.cover, t)!,
      coverEdge: Color.lerp(coverEdge, other.coverEdge, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
    );
  }
}
