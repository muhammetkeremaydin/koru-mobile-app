import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show HapticFeedback;

import '../../../core/format/dates.dart';
import '../../../core/theme/koru_colors.dart';
import '../../../core/theme/koru_text.dart';
import '../../../core/widgets/widgets.dart';
import '../../../data/models/models.dart';

/// "Planlandı", "Yapıldı", "Geçti", "İptal edildi".
String meetingStatusLabel(Meeting m, DateTime now) => switch (m.status) {
      MeetingStatus.done => 'Yapıldı',
      MeetingStatus.cancelled => 'İptal edildi',
      MeetingStatus.planned => m.date.isBefore(now) ? 'Geçti' : 'Planlandı',
    };

/// Icon + text line used for date, place and chapters.
class InfoLine extends StatelessWidget {
  const InfoLine({super.key, required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final c = KoruColors.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: c.muted),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text, style: Theme.of(context).textTheme.bodyMedium),
          ),
        ],
      ),
    );
  }
}

/// "Buluşma ★ 9 · Kitap ★ 8" from the member's own ratings.
String? myRatingsLabel(MeetingHistoryItem item) {
  final parts = [
    if (item.myMeetingRating != null) 'Buluşma ★ ${item.myMeetingRating}',
    if (item.myBookRating != null) 'Kitap ★ ${item.myBookRating}',
  ];
  return parts.isEmpty ? null : parts.join(' · ');
}

/// One line of a meeting list, like a row in the club's notebook:
/// date on the left, book and place in the middle, ratings on the right.
class MeetingRow extends StatelessWidget {
  const MeetingRow({super.key, required this.item, required this.onTap});

  final MeetingHistoryItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = KoruColors.of(context);
    final text = Theme.of(context).textTheme;
    final m = item.meeting;
    final ratings = myRatingsLabel(item);
    final cancelled = m.status == MeetingStatus.cancelled;
    return InkWell(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: c.border)),
        ),
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            SizedBox(
              width: 48,
              child: Column(
                children: [
                  Text('${m.date.day}', style: text.headlineSmall),
                  Text(
                    formatShortMonth(m.date),
                    style: text.labelMedium?.copyWith(color: c.muted),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.book.title,
                    style: text.titleMedium?.copyWith(
                      decoration: cancelled ? TextDecoration.lineThrough : null,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${item.book.author} · ${m.location}',
                    style: text.bodySmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            if (ratings != null) ...[
              const SizedBox(width: 8),
              Text(
                ratings.replaceAll(' · ', '\n'),
                textAlign: TextAlign.end,
                style: text.labelMedium?.copyWith(color: c.accentText),
              ),
            ],
            Icon(Icons.chevron_right, color: c.muted),
          ],
        ),
      ),
    );
  }
}

/// "Kerem, Elif ve sen"; the member always comes last.
String attendeeNames(List<GroupMember> people, String uid) {
  final names = [
    for (final p in people)
      if (p.uid != uid) p.name,
    if (people.any((p) => p.uid == uid)) 'sen',
  ];
  if (names.length < 2) return names.isEmpty ? '' : trCapitalize(names.single);
  return '${names.sublist(0, names.length - 1).join(', ')} ve ${names.last}';
}

/// Avatars, how many are coming and their names.
class AttendeeLine extends StatelessWidget {
  const AttendeeLine({super.key, required this.people, required this.uid});

  final List<GroupMember> people;
  final String uid;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    if (people.isEmpty) {
      return Text(
        'Henüz kimse geleceğini söylemedi.',
        style: text.bodySmall,
      );
    }
    return Row(
      children: [
        AvatarStack(people: [for (final p in people) (p.name, p.color)]),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${people.length} kişi geliyor', style: text.titleSmall),
              Text(
                attendeeNames(people, uid),
                style: text.bodySmall,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// The single main action of a planned meeting: "Geliyorum", or the
/// member's answer with a quiet way to change it. The button turns into
/// the answer with a short fade and a light tap of haptics.
class RsvpControl extends StatelessWidget {
  const RsvpControl({super.key, required this.coming, required this.onAnswer});

  /// null = not answered yet.
  final bool? coming;
  final ValueChanged<bool> onAnswer;

  void _answer(bool value) {
    HapticFeedback.selectionClick();
    onAnswer(value);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedSize(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
      alignment: Alignment.topCenter,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 220),
        child: KeyedSubtree(
          key: ValueKey(coming),
          child: _control(context),
        ),
      ),
    );
  }

  Widget _control(BuildContext context) {
    final c = KoruColors.of(context);
    final text = Theme.of(context).textTheme;
    if (coming == true) {
      return Row(
        children: [
          Icon(Icons.check_circle, color: c.primary),
          const SizedBox(width: 8),
          Expanded(child: Text('Geliyorsun', style: text.titleSmall)),
          TextButton(
            onPressed: () => _answer(false),
            child: const Text('Gelemiyorum'),
          ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KoruPrimaryButton(
          label: 'Geliyorum',
          icon: Icons.check,
          onPressed: () => _answer(true),
        ),
        if (coming == false)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text('Gelemeyeceğini söyledin.', style: text.bodySmall),
          ),
      ],
    );
  }
}
