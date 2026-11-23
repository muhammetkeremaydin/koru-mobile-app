import 'package:flutter/material.dart';

import '../theme/koru_colors.dart';
import '../theme/koru_text.dart';

/// Shared look of every selectable box: surface + hairline at rest,
/// highlighter + ink outline when selected (shape and fill change, not only
/// colour, so the state is visible without colour vision).
class _ChoiceBox extends StatelessWidget {
  const _ChoiceBox({
    required this.selected,
    required this.onTap,
    required this.child,
    required this.semanticLabel,
    this.minHeight = 40,
  });

  final bool selected;
  final VoidCallback? onTap;
  final Widget child;
  final String semanticLabel;
  final double minHeight;

  @override
  Widget build(BuildContext context) {
    final c = KoruColors.of(context);
    const radius = BorderRadius.all(Radius.circular(4));
    // One semantics node per box: its label, button role, selected state
    // and the InkWell's tap action; the visible text is not read twice.
    return Semantics(
      container: true,
      button: true,
      selected: selected,
      label: semanticLabel,
      child: Material(
        color: selected ? c.highlight : c.surface,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(
            color: selected ? c.ink : c.border,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: ExcludeSemantics(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: minHeight),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

/// Small selectable tag ("Okuyorum", "Favorilerime ekle").
class KoruChip extends StatelessWidget {
  const KoruChip({
    super.key,
    required this.label,
    this.selected = false,
    this.onTap,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final c = KoruColors.of(context);
    final color = selected ? c.onHighlight : c.text;
    final i = icon;
    return _ChoiceBox(
      selected: selected,
      onTap: onTap,
      semanticLabel: label,
      minHeight: 36,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (i != null) ...[
              Icon(i, size: 18, color: color),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: Theme.of(context)
                  .textTheme
                  .labelMedium
                  ?.copyWith(color: color),
            ),
          ],
        ),
      ),
    );
  }
}

class KoruSegment<T> {
  const KoruSegment(this.value, this.label);

  final T value;
  final String label;
}

/// Equal-width tabs inside a screen ("Kitap | Buluşma",
/// "Okuyorum | Bitirdim | Bıraktım").
class KoruSegmented<T> extends StatelessWidget {
  const KoruSegmented({
    super.key,
    required this.segments,
    required this.selected,
    required this.onChanged,
  });

  final List<KoruSegment<T>> segments;
  final T selected;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = KoruColors.of(context);
    final base = Theme.of(context).textTheme.labelLarge;
    return Row(
      children: [
        for (var i = 0; i < segments.length; i++) ...[
          if (i > 0) const SizedBox(width: 4),
          Expanded(
            child: _ChoiceBox(
              selected: segments[i].value == selected,
              onTap: () => onChanged(segments[i].value),
              semanticLabel: segments[i].label,
              minHeight: 44,
              child: Center(
                child: Text(
                  segments[i].label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: base?.copyWith(
                    color: segments[i].value == selected
                        ? c.onHighlight
                        : c.text,
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// 1 to [max] rating as a grid of [perRow] boxes (screen 06 and 10).
class RatingGrid extends StatelessWidget {
  const RatingGrid({
    super.key,
    required this.value,
    required this.onChanged,
    this.max = 10,
    this.perRow = 5,
  });

  final int? value;
  final ValueChanged<int> onChanged;
  final int max;
  final int perRow;

  @override
  Widget build(BuildContext context) {
    final c = KoruColors.of(context);
    final base = Theme.of(context).textTheme.titleMedium;
    final rows = (max + perRow - 1) ~/ perRow;
    return Column(
      children: [
        for (var r = 0; r < rows; r++) ...[
          if (r > 0) const SizedBox(height: 6),
          Row(
            children: [
              for (var i = 0; i < perRow; i++) ...[
                if (i > 0) const SizedBox(width: 5),
                Expanded(
                  child: _ratingCell(r * perRow + i + 1, c, base),
                ),
              ],
            ],
          ),
        ],
      ],
    );
  }

  Widget _ratingCell(int n, KoruColors c, TextStyle? base) {
    if (n > max) return const SizedBox.shrink();
    final selected = n == value;
    final style = base == null
        ? null
        : koruWeight(base, selected ? 700 : 500)
            .copyWith(color: selected ? c.onHighlight : c.text);
    return _ChoiceBox(
      selected: selected,
      onTap: () => onChanged(n),
      semanticLabel: 'Puan $n',
      minHeight: 44,
      child: Center(child: Text('$n', style: style)),
    );
  }
}
