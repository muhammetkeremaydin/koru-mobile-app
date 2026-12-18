import 'package:flutter/material.dart';

import '../theme/koru_colors.dart';
import '../theme/koru_text.dart';

/// Drawn cover for books without a picture: cloth colour, gold edge,
/// darker spine, a small star and, when there is room, the title.
/// Each [title] always gets the same cloth colour.
class BookCover extends StatelessWidget {
  const BookCover({
    super.key,
    this.title,
    this.width = 52,
    this.height = 76,
    this.semanticLabel,
  });

  final String? title;
  final double width;
  final double height;

  /// Book title for screen readers; null = decorative.
  final String? semanticLabel;

  /// Below this width the title would be too small to read.
  static const double minTitleWidth = 72;

  static const List<Color> cloths = [
    Color(0xFF23525B), // petrol
    Color(0xFF6B2F36), // burgundy
    Color(0xFF2B4468), // navy
    Color(0xFF3D5A3C), // moss
    Color(0xFF5A3F63), // plum
    Color(0xFF7A4A2B), // leather
  ];

  static Color clothFor(String title) {
    final hash = title.codeUnits
        .fold<int>(8, (hash, unit) => (hash * 31 + unit) & 0x3fffffff);
    return cloths[hash % cloths.length];
  }

  /// Small enough for the longest word, so "Tutunamayanlar" stays whole.
  double _titleSize(String title) {
    final longest = title
        .split(' ')
        .fold<int>(1, (a, word) => word.length > a ? word.length : a);
    final fits = width * 0.74 / (longest * 0.68);
    return fits < width * 0.13 ? fits : width * 0.13;
  }

  @override
  Widget build(BuildContext context) {
    final c = KoruColors.of(context);
    final t = title;
    final edge = (width / 30).clamp(2.0, 6.0).toDouble();
    final showTitle = t != null && width >= minTitleWidth;
    final cover = Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: t == null ? c.cover : clothFor(t),
        border: Border.all(color: c.coverEdge, width: edge),
        borderRadius: const BorderRadius.all(Radius.circular(3)),
        boxShadow: const [
          BoxShadow(color: Color(0x2E000000), offset: Offset(4, 5)),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            left: 0,
            top: 0,
            bottom: 0,
            width: (width / 18).clamp(3.0, 10.0).toDouble(),
            child: const ColoredBox(color: Color(0x40000000)),
          ),
          Align(
            alignment: Alignment(0, showTitle ? -0.7 : -0.45),
            child: Icon(Icons.star, size: width * 0.24, color: c.coverEdge),
          ),
          if (showTitle)
            Align(
              alignment: const Alignment(0, 0.45),
              child: Padding(
                padding: EdgeInsets.fromLTRB(width * 0.12, 0, width * 0.06, 0),
                // RichText: part of the drawing, so it does not grow with
                // the system text size (the title is next to it as text).
                child: RichText(
                  textAlign: TextAlign.center,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  text: TextSpan(
                    text: t,
                    style: koruStyle(
                      KoruFonts.body,
                      _titleSize(t),
                      500,
                      height: 1.2,
                      color: const Color(0xFFF3E9D2),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
    final label = semanticLabel;
    return label == null
        ? ExcludeSemantics(child: cover)
        : Semantics(
            image: true,
            label: label,
            child: ExcludeSemantics(child: cover),
          );
  }
}
