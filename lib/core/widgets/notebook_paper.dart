import 'package:flutter/material.dart';

import '../theme/koru_colors.dart';

/// Ruled notebook paper behind a screen: horizontal lines every
/// [lineSpacing] and a red margin line, as in the mockups.
class NotebookPaper extends StatelessWidget {
  const NotebookPaper({
    super.key,
    required this.child,
    this.ruled = true,
    this.lineSpacing = 32,
    this.marginX = 10,
  });

  final Widget child;
  final bool ruled;
  final double lineSpacing;
  final double marginX;

  @override
  Widget build(BuildContext context) {
    final c = KoruColors.of(context);
    return ColoredBox(
      color: c.paper,
      child: CustomPaint(
        painter: ruled
            ? _PaperPainter(
                line: c.paperLine,
                margin: c.marginRule,
                spacing: lineSpacing,
                marginX: marginX,
              )
            : null,
        // Fill the screen even when the content is short, otherwise the
        // paper would end with the last button of a form.
        child: SizedBox.expand(child: child),
      ),
    );
  }
}

class _PaperPainter extends CustomPainter {
  const _PaperPainter({
    required this.line,
    required this.margin,
    required this.spacing,
    required this.marginX,
  });

  final Color line;
  final Color margin;
  final double spacing;
  final double marginX;

  @override
  void paint(Canvas canvas, Size size) {
    final linePaint = Paint()
      ..color = line
      ..strokeWidth = 1;
    for (var y = spacing; y < size.height; y += spacing) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), linePaint);
    }
    final marginPaint = Paint()
      ..color = margin
      ..strokeWidth = 1.5;
    canvas.drawLine(
        Offset(marginX, 0), Offset(marginX, size.height), marginPaint);
  }

  @override
  bool shouldRepaint(_PaperPainter old) =>
      old.line != line ||
      old.margin != margin ||
      old.spacing != spacing ||
      old.marginX != marginX;
}
