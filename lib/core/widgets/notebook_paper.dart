import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../layout/adaptive.dart';

import '../theme/koru_colors.dart';

/// Ruled notebook paper behind a screen: horizontal lines every
/// [lineSpacing] and a red margin line, as in the mockups.
///
/// The paper always fills the screen, but the content stays in a centred
/// column of at most [maxContentWidth] and out of the notch and the rounded
/// corners, so a screen still reads well when the phone is turned sideways.
/// The margin line moves with the column.
class NotebookPaper extends StatelessWidget {
  const NotebookPaper({
    super.key,
    required this.child,
    this.ruled = true,
    this.lineSpacing = 32,
    this.marginX = 10,
    this.maxContentWidth = kReadableWidth,
  });

  final Widget child;
  final bool ruled;
  final double lineSpacing;
  final double marginX;
  final double maxContentWidth;

  @override
  Widget build(BuildContext context) {
    final c = KoruColors.of(context);
    return ColoredBox(
      color: c.paper,
      child: LayoutBuilder(
        builder: (context, box) {
          final pad = MediaQuery.paddingOf(context);
          final free = math.max(0.0, box.maxWidth - pad.left - pad.right);
          final width = math.min(maxContentWidth, free);
          final left = pad.left + (free - width) / 2;
          return CustomPaint(
            painter: ruled
                ? _PaperPainter(
                    line: c.paperLine,
                    margin: c.marginRule,
                    spacing: lineSpacing,
                    marginX: left + marginX,
                  )
                : null,
            // Fill the screen even when the content is short, otherwise the
            // paper would end with the last button of a form.
            child: SizedBox.expand(
              child: Padding(
                padding: EdgeInsets.only(
                  left: left,
                  right: math.max(0.0, box.maxWidth - left - width),
                ),
                // The side insets are used up above; lists inside must not
                // add them a second time.
                child: MediaQuery.removePadding(
                  context: context,
                  removeLeft: true,
                  removeRight: true,
                  child: child,
                ),
              ),
            ),
          );
        },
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
