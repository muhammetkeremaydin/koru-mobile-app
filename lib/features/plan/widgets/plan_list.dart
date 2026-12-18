import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show HapticFeedback;

import '../../../core/theme/koru_colors.dart';
import '../../../core/widgets/widgets.dart';
import '../../../data/models/models.dart';

/// The ranking of suggested books. Rows have a fixed height so that they
/// can slide to their new place when a vote changes the order.
class PlanList extends StatelessWidget {
  const PlanList({
    super.key,
    required this.items,
    required this.uid,
    required this.memberCount,
    required this.onVote,
    this.onOpen,
  });

  final List<PlanItem> items;

  /// The member looking at the list ("Öneren: Sen").
  final String uid;
  final int memberCount;
  final ValueChanged<PlanItem> onVote;

  /// Row menu; null = rows are not tappable.
  final ValueChanged<PlanItem>? onOpen;

  static const Duration slide = Duration(milliseconds: 380);

  @override
  Widget build(BuildContext context) {
    final rowHeight = 46 + MediaQuery.textScalerOf(context).scale(64);
    // Built in a stable order (by id) so every row keeps its element and
    // only its position animates.
    final rows = [
      for (final (i, item) in items.indexed) (rank: i, item: item),
    ]..sort((a, b) => a.item.id.compareTo(b.item.id));
    final open = onOpen;
    return AnimatedContainer(
      duration: slide,
      height: rowHeight * items.length,
      child: Stack(
        children: [
          for (final row in rows)
            AnimatedPositioned(
              key: ValueKey(row.item.id),
              duration: slide,
              curve: Curves.easeInOutCubic,
              top: rowHeight * row.rank,
              left: 0,
              right: 0,
              height: rowHeight,
              child: _PlanRow(
                rank: row.rank + 1,
                item: row.item,
                suggestedByMe: row.item.suggestedByUid == uid,
                memberCount: memberCount,
                onVote: () => onVote(row.item),
                onOpen: open == null ? null : () => open(row.item),
              ),
            ),
        ],
      ),
    );
  }
}

class _PlanRow extends StatelessWidget {
  const _PlanRow({
    required this.rank,
    required this.item,
    required this.suggestedByMe,
    required this.memberCount,
    required this.onVote,
    this.onOpen,
  });

  final int rank;
  final PlanItem item;
  final bool suggestedByMe;
  final int memberCount;
  final VoidCallback onVote;
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final c = KoruColors.of(context);
    final text = Theme.of(context).textTheme;
    final by = suggestedByMe ? 'Sen' : item.suggestedByName ?? 'eski üye';
    // Opaque, so rows do not show through each other while they slide.
    return Material(
      color: c.paper,
      shape: Border(bottom: BorderSide(color: c.border)),
      child: InkWell(
        onTap: onOpen,
        child: Row(
          children: [
            SizedBox(
              width: 28,
              child: Text(
                '$rank',
                style: text.headlineMedium?.copyWith(
                  color: rank == 1 && item.votes > 0 ? c.accentText : c.muted,
                ),
              ),
            ),
            BookThumb(
              url: item.book.coverUrl,
              title: item.book.title,
              width: 48,
              height: 70,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.book.title,
                    style: text.titleMedium,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    item.book.author,
                    style: text.bodySmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    'Öneren: $by',
                    style: text.bodySmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 6),
                  VoteBar(votes: item.votes, members: memberCount),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                VoteButton(
                  bookTitle: item.book.title,
                  mine: item.mine,
                  onTap: onVote,
                ),
                const SizedBox(height: 4),
                Text('${item.votes} oy', style: text.bodySmall),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// One small block per member, filled for every vote.
class VoteBar extends StatelessWidget {
  const VoteBar({super.key, required this.votes, required this.members});

  final int votes;
  final int members;

  static const int maxBlocks = 10;

  @override
  Widget build(BuildContext context) {
    final c = KoruColors.of(context);
    final blocks = members.clamp(1, maxBlocks);
    final filled =
        members <= maxBlocks ? votes : (votes * blocks / members).ceil();
    return ExcludeSemantics(
      child: Row(
        children: [
          for (var i = 0; i < blocks; i++)
            Flexible(
              child: AnimatedContainer(
                duration: PlanList.slide,
                height: 5,
                constraints: const BoxConstraints(maxWidth: 14),
                margin: const EdgeInsets.only(right: 4),
                decoration: BoxDecoration(
                  color: i < filled ? c.primary : c.border,
                  borderRadius: const BorderRadius.all(Radius.circular(1)),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// "Oy ver" / "Oyum": fills with colour when the vote is here.
class VoteButton extends StatelessWidget {
  const VoteButton({
    super.key,
    required this.bookTitle,
    required this.mine,
    required this.onTap,
  });

  final String bookTitle;
  final bool mine;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = KoruColors.of(context);
    final style = Theme.of(context).textTheme.labelMedium;
    const radius = BorderRadius.all(Radius.circular(4));
    final color = mine ? c.onPrimary : c.text;
    return Semantics(
      container: true,
      button: true,
      selected: mine,
      label: mine ? '$bookTitle, oyun burada' : '$bookTitle için oy ver',
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        constraints: const BoxConstraints(minWidth: 84, minHeight: 44),
        decoration: BoxDecoration(
          color: mine ? c.primary : c.surface,
          border: Border.all(color: mine ? c.primary : c.ink, width: 1.5),
          borderRadius: radius,
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: radius,
            onTap: () {
              HapticFeedback.selectionClick();
              onTap();
            },
            child: ExcludeSemantics(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (mine) ...[
                      Icon(Icons.check, size: 16, color: color),
                      const SizedBox(width: 4),
                    ],
                    Text(
                      mine ? 'Oyum' : 'Oy ver',
                      style: style?.copyWith(color: color),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
