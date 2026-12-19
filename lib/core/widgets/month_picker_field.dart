import 'package:flutter/material.dart';

import '../format/dates.dart';
import '../layout/adaptive.dart';
import '../theme/koru_colors.dart';
import 'koru_choice.dart';

/// Field that shows a month ("Ekim 2026") and opens a small month grid,
/// for "Bitirdiğin tarih". Months after [last] cannot be picked.
///
/// A month picker instead of Material's date picker: the day is not
/// needed, and the Turkish date picker would need flutter_localizations.
class MonthPickerField extends StatelessWidget {
  const MonthPickerField({
    super.key,
    required this.label,
    required this.value,
    required this.last,
    required this.onChanged,
  });

  final String label;
  final DateTime value;
  final DateTime last;
  final ValueChanged<DateTime> onChanged;

  Future<void> _open(BuildContext context) async {
    final picked = await showKoruSheet<DateTime>(
      context: context,
      showDragHandle: true,
      builder: (context) => _MonthSheet(initial: value, last: last),
    );
    if (picked != null) onChanged(picked);
  }

  @override
  Widget build(BuildContext context) {
    final c = KoruColors.of(context);
    final text = Theme.of(context).textTheme;
    const radius = BorderRadius.all(Radius.circular(4));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: text.labelMedium?.copyWith(color: c.muted)),
        const SizedBox(height: 6),
        Semantics(
          button: true,
          label: '$label: ${formatMonthYear(value)}',
          child: ExcludeSemantics(
            child: Material(
              color: c.surface,
              shape: RoundedRectangleBorder(
                borderRadius: radius,
                side: BorderSide(color: c.ink, width: 1.2),
              ),
              child: InkWell(
                borderRadius: radius,
                onTap: () => _open(context),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 13,
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.calendar_today_outlined,
                          size: 20, color: c.muted),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          formatMonthYear(value),
                          style: text.bodyLarge,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _MonthSheet extends StatefulWidget {
  const _MonthSheet({required this.initial, required this.last});

  final DateTime initial;
  final DateTime last;

  @override
  State<_MonthSheet> createState() => _MonthSheetState();
}

class _MonthSheetState extends State<_MonthSheet> {
  late int _year = widget.initial.year;

  bool _allowed(int month) =>
      _year < widget.last.year ||
      (_year == widget.last.year && month <= widget.last.month);

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  tooltip: 'Önceki yıl',
                  icon: const Icon(Icons.chevron_left),
                  onPressed: () => setState(() => _year--),
                ),
                SizedBox(
                  width: 80,
                  child: Text(
                    '$_year',
                    textAlign: TextAlign.center,
                    style: text.titleLarge,
                  ),
                ),
                IconButton(
                  tooltip: 'Sonraki yıl',
                  icon: const Icon(Icons.chevron_right),
                  onPressed: _year < widget.last.year
                      ? () => setState(() => _year++)
                      : null,
                ),
              ],
            ),
            const SizedBox(height: 12),
            GridView.count(
              // Two rows instead of three when the phone is sideways.
              crossAxisCount: context.isLandscape ? 6 : 4,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 6,
              crossAxisSpacing: 6,
              childAspectRatio: 2.2,
              children: [
                for (var m = 1; m <= 12; m++)
                  Opacity(
                    opacity: _allowed(m) ? 1 : 0.4,
                    child: KoruChip(
                      label: kMonths[m - 1].substring(0, 3),
                      selected: _year == widget.initial.year &&
                          m == widget.initial.month,
                      onTap: _allowed(m)
                          ? () => Navigator.of(context).pop(DateTime(_year, m))
                          : null,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
