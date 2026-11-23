import 'package:flutter/material.dart';

import '../theme/koru_colors.dart';
import '../theme/koru_text.dart';

/// Upper-case label on a yellow highlighter stripe (section eyebrows such as
/// "SIRADAKİ BULUŞMA").
class HighlightLabel extends StatelessWidget {
  const HighlightLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final c = KoruColors.of(context);
    final style = Theme.of(context)
        .textTheme
        .labelSmall
        ?.copyWith(color: c.onHighlight);
    return DecoratedBox(
      decoration: BoxDecoration(color: c.highlight),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        child: Text(trUpper(text), style: style),
      ),
    );
  }
}

/// Strong ink line between sections.
class InkRule extends StatelessWidget {
  const InkRule({super.key, this.thickness = 2});

  final double thickness;

  @override
  Widget build(BuildContext context) {
    return Container(height: thickness, color: KoruColors.of(context).ink);
  }
}
