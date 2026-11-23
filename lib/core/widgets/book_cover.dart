import 'package:flutter/material.dart';

import '../theme/koru_colors.dart';

/// Placeholder cover until Open Library covers are loaded: cloth colour,
/// gold edge, darker spine and a small star.
class BookCover extends StatelessWidget {
  const BookCover({
    super.key,
    this.width = 52,
    this.height = 76,
    this.semanticLabel,
  });

  final double width;
  final double height;

  /// Book title for screen readers; null = decorative.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final c = KoruColors.of(context);
    final edge = (width / 30).clamp(2.0, 6.0).toDouble();
    final cover = Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: c.cover,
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
            alignment: const Alignment(0, -0.45),
            child: Icon(Icons.star, size: width * 0.24, color: c.coverEdge),
          ),
        ],
      ),
    );
    final label = semanticLabel;
    return label == null
        ? ExcludeSemantics(child: cover)
        : Semantics(image: true, label: label, child: cover);
  }
}
