import 'package:flutter/material.dart';

import '../../../core/theme/koru_colors.dart';
import '../../../core/theme/koru_text.dart';
import '../../../core/widgets/widgets.dart';
import '../../../data/models/models.dart';

/// "Ahmet Efe Gürel" -> "AG", "Efe" -> "E".
String initialsOf(String name) {
  final words =
      name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
  if (words.isEmpty) return '?';
  final first = words.first.substring(0, 1);
  final last = words.length > 1 ? words.last.substring(0, 1) : '';
  return trUpper('$first$last');
}

/// Initials square with the yellow offset shadow, name, role and club.
class ProfileHeader extends StatelessWidget {
  const ProfileHeader({
    super.key,
    required this.name,
    required this.group,
    required this.onAccount,
    this.role,
  });

  final String name;
  final String group;
  final String? role;
  final VoidCallback onAccount;

  @override
  Widget build(BuildContext context) {
    final c = KoruColors.of(context);
    final text = Theme.of(context).textTheme;
    final r = role;
    return Row(
      children: [
        ExcludeSemantics(
          child: Container(
            width: 72,
            height: 72,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: c.primary,
              border: Border.all(color: c.ink, width: 2),
              borderRadius: const BorderRadius.all(Radius.circular(6)),
              boxShadow: [
                BoxShadow(color: c.highlight, offset: const Offset(5, 6)),
              ],
            ),
            child: Text(
              initialsOf(name),
              style: text.headlineMedium?.copyWith(color: c.onPrimary),
            ),
          ),
        ),
        const SizedBox(width: 20),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (r != null) ...[
                HighlightLabel(r),
                const SizedBox(height: 6),
              ],
              Text(name, style: text.headlineMedium),
              Text(group, style: text.bodySmall),
            ],
          ),
        ),
        IconButton(
          tooltip: 'Hesap',
          icon: const Icon(Icons.settings_outlined),
          onPressed: onAccount,
        ),
      ],
    );
  }
}

/// The numbers under the name, separated by thin lines.
class StatsRow extends StatelessWidget {
  const StatsRow({super.key, required this.values});

  /// (number, label)
  final List<(String, String)> values;

  @override
  Widget build(BuildContext context) {
    final c = KoruColors.of(context);
    final text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: c.border)),
      ),
      child: Row(
        children: [
          for (final (i, (number, label)) in values.indexed)
            Expanded(
              child: Container(
                decoration: i == 0
                    ? null
                    : BoxDecoration(
                        border: Border(left: BorderSide(color: c.border)),
                      ),
                child: MergeSemantics(
                  child: Column(
                    children: [
                      Text(number, style: text.headlineMedium),
                      Text(label, style: text.bodySmall),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// One book of "Okuduklarım": cover, title, where it was read and the
/// rating (or the status when there is no rating).
class ShelfRow extends StatelessWidget {
  const ShelfRow({super.key, required this.item});

  final ShelfItem item;

  static String resultLabel(BookReviewInput input) {
    final rating = input.rating;
    if (rating != null) return '★ $rating';
    return switch (input.status) {
      ReadingStatus.reading => 'okunuyor',
      ReadingStatus.finished => 'bitti',
      ReadingStatus.abandoned => 'bırakıldı',
    };
  }

  @override
  Widget build(BuildContext context) {
    final c = KoruColors.of(context);
    final text = Theme.of(context).textTheme;
    final club = item.review.source == BookReviewSource.club;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: c.border)),
      ),
      child: Row(
        children: [
          BookThumb(
            url: item.book.coverUrl,
            title: item.book.title,
            width: 36,
            height: 52,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.book.title, style: text.titleMedium),
                Text(item.book.author, style: text.bodySmall),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              ColoredBox(
                color: club ? c.highlight : c.alt,
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  child: Text(
                    club ? 'KULÜP' : 'KENDİ',
                    style: text.labelSmall
                        ?.copyWith(color: club ? c.onHighlight : c.text),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                resultLabel(item.review.input),
                style: text.labelMedium?.copyWith(color: c.accentText),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
