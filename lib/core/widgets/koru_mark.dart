import 'package:flutter/material.dart';

import '../theme/koru_colors.dart';

/// The Koru mark: an open book on a highlighter square with an ink
/// outline and shadow. Same drawing as the launcher icon.
class KoruMark extends StatelessWidget {
  const KoruMark({super.key, this.size = 36});

  final double size;

  @override
  Widget build(BuildContext context) {
    final c = KoruColors.of(context);
    return ExcludeSemantics(
      child: CustomPaint(
        size: Size.square(size),
        painter: _MarkPainter(
          square: c.highlight,
          line: c.onHighlight,
          outline: c.ink,
        ),
      ),
    );
  }
}

class _MarkPainter extends CustomPainter {
  const _MarkPainter({
    required this.square,
    required this.line,
    required this.outline,
  });

  final Color square;
  final Color line;
  final Color outline;

  @override
  void paint(Canvas canvas, Size size) {
    final shift = size.width * 0.08;
    final side = size.width - shift;
    final box = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 0, side, side),
      Radius.circular(side * 0.14),
    );
    canvas.drawRRect(box.shift(Offset(shift, shift)), Paint()..color = outline);
    canvas.drawRRect(box, Paint()..color = square);
    canvas.drawRRect(
      box,
      Paint()
        ..color = outline
        ..style = PaintingStyle.stroke
        ..strokeWidth = side * 0.045,
    );

    // The book is drawn on a 24 x 24 grid, left page mirrored to the right.
    canvas.save();
    canvas.translate(side * 0.17, side * 0.16);
    canvas.scale(side * 0.66 / 24);
    final book = Path();
    for (final side in const [-1.0, 1.0]) {
      double x(double fromSpine) => 12 + side * fromSpine;
      book
        ..moveTo(12, 7)
        ..cubicTo(x(2), 5.2, x(5), 4.5, x(9), 4.5)
        ..lineTo(x(9), 17.5)
        ..cubicTo(x(5), 17.5, x(2), 18.2, 12, 20);
    }
    book
      ..moveTo(12, 7)
      ..lineTo(12, 20);
    canvas.drawPath(
      book,
      Paint()
        ..color = line
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.7
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_MarkPainter old) =>
      old.square != square || old.line != line || old.outline != outline;
}
