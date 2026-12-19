import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../app/data_sync.dart';
import '../../app/routes.dart';
import '../../app/session_controller.dart';
import '../../core/format/dates.dart';
import '../../core/theme/koru_colors.dart';
import '../../core/widgets/widgets.dart';
import '../../data/local/local_store.dart';
import '../../data/models/models.dart';
import '../common/load_state_view.dart';
import '../meetings/new_meeting_page.dart';
import '../meetings/widgets/meeting_widgets.dart';
import 'home_view_model.dart';

/// 03 · Ana sayfa: the club, the next meeting with "Geliyorum" one tap
/// away, the book ahead in the vote and the last meeting.
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionController>();
    final uid = session.uid;
    final groupId = session.groupId;
    return Scaffold(
      appBar: KoruAppBar(subtitle: session.groupName),
      body: uid == null || groupId == null
          ? const SizedBox.shrink()
          : ChangeNotifierProvider(
              key: ValueKey('$uid/$groupId'),
              create: (context) => HomeViewModel(
                store: context.read<LocalStore>(),
                sync: context.read<DataSync>(),
                uid: uid,
                groupId: groupId,
              )..load(),
              child: const _HomeBody(),
            ),
    );
  }
}

class _HomeBody extends StatelessWidget {
  const _HomeBody();

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<HomeViewModel>();
    return LoadStateView(
      viewModel: vm,
      builder: (context) {
        final text = Theme.of(context).textTheme;
        final next = vm.next;
        final last = vm.last;
        final leader = vm.leader;
        final club = _ClubCard(
          name: context.watch<SessionController>().groupName ?? '',
          memberCount: vm.memberCount,
          onNewMeeting: vm.canManage ? () => openNewMeeting(context) : null,
        );
        final nextPart = <Widget>[
          const Align(
            alignment: Alignment.centerLeft,
            child: HighlightLabel('Sıradaki buluşma'),
          ),
          const SizedBox(height: 14),
          if (next == null)
            Text(
              'Planlanmış buluşma yok. Sıradaki kitabı Plan '
              'sekmesinden önerebilirsin.',
              style: text.bodyLarge,
            )
          else
            _NextMeetingCard(
              item: next,
              attendees: vm.attendees,
              uid: vm.uid,
              onOpen: () => context.go(Routes.meeting(next.meeting.id)),
              onAnswer: (coming) => vm.answerNext(coming: coming),
            ),
        ];
        final morePart = <Widget>[
          if (leader != null) ...[
            const SizedBox(height: 32),
            const Align(
              alignment: Alignment.centerLeft,
              child: HighlightLabel('Oylamada önde'),
            ),
            _LeaderRow(
              leader: leader,
              onTap: () => context.go(Routes.plan),
            ),
          ],
          if (last != null) ...[
            const SizedBox(height: 32),
            const Align(
              alignment: Alignment.centerLeft,
              child: HighlightLabel('Son buluşma'),
            ),
            const SizedBox(height: 6),
            MeetingRow(
              item: last,
              onTap: () => context.go(Routes.meeting(last.meeting.id)),
            ),
          ],
        ];
        return NotebookPaper(
          child: LayoutBuilder(
            builder: (context, box) {
              // Sideways: the club and the vote on the left, the next
              // meeting (with its RSVP) on the right, both in view.
              if (context.showsTwoPanes(box.maxWidth)) {
                return TwoPaneLists(
                  start: [club, ...morePart],
                  end: nextPart,
                );
              }
              return ListView(
                padding: const EdgeInsets.fromLTRB(28, 24, 20, 32),
                children: [
                  club,
                  const SizedBox(height: 28),
                  ...nextPart,
                  ...morePart,
                ],
              );
            },
          ),
        );
      },
    );
  }
}

class _NextMeetingCard extends StatelessWidget {
  const _NextMeetingCard({
    required this.item,
    required this.attendees,
    required this.uid,
    required this.onOpen,
    required this.onAnswer,
  });

  final MeetingHistoryItem item;
  final List<GroupMember> attendees;
  final String uid;
  final VoidCallback onOpen;
  final ValueChanged<bool> onAnswer;

  @override
  Widget build(BuildContext context) {
    final c = KoruColors.of(context);
    final text = Theme.of(context).textTheme;
    final m = item.meeting;
    final now = DateTime.now();
    final chapters = m.chapterRange;
    return Material(
      color: c.surface,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.all(Radius.circular(6)),
        side: BorderSide(color: c.ink, width: 1.5),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            InkWell(
              onTap: onOpen,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  BookThumb(
                    url: item.book.coverUrl,
                    title: item.book.title,
                    width: 76,
                    height: 112,
                    semanticLabel: '${item.book.title} kapağı',
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          relativeDay(m.date, now),
                          style: text.labelMedium?.copyWith(
                            color: c.accentText,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(item.book.title, style: text.titleLarge),
                        Text(item.book.author, style: text.bodySmall),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right, color: c.muted),
                ],
              ),
            ),
            const SizedBox(height: 10),
            InfoLine(
              icon: Icons.event_outlined,
              text: '${formatDay(m.date)} · ${formatTime(m.date)}',
            ),
            InfoLine(icon: Icons.place_outlined, text: m.location),
            if (chapters != null)
              InfoLine(icon: Icons.bookmark_outline, text: chapters),
            const SizedBox(height: 16),
            AttendeeLine(people: attendees, uid: uid),
            const SizedBox(height: 14),
            RsvpControl(coming: item.coming, onAnswer: onAnswer),
          ],
        ),
      ),
    );
  }
}

/// Dark card on top: the club and, for owners and admins, "Yeni buluşma".
class _ClubCard extends StatelessWidget {
  const _ClubCard({
    required this.name,
    required this.memberCount,
    this.onNewMeeting,
  });

  final String name;
  final int memberCount;

  /// null = the member may not create meetings.
  final VoidCallback? onNewMeeting;

  @override
  Widget build(BuildContext context) {
    final c = KoruColors.of(context);
    final text = Theme.of(context).textTheme;
    final create = onNewMeeting;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: c.inverse,
        border: Border.all(color: c.ink, width: 1.5),
        borderRadius: const BorderRadius.all(Radius.circular(6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (memberCount > 0) ...[
            Align(
              alignment: Alignment.centerLeft,
              child: HighlightLabel('$memberCount üye'),
            ),
            const SizedBox(height: 14),
          ],
          Text(name, style: text.displaySmall?.copyWith(color: c.onInverse)),
          const SizedBox(height: 8),
          Text(
            'Sıradaki kitap, kimin geleceği ve oylama burada.',
            style: text.bodyMedium?.copyWith(color: c.onInverse),
          ),
          if (create != null) ...[
            const SizedBox(height: 18),
            DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: const BorderRadius.all(Radius.circular(4)),
                boxShadow: [
                  BoxShadow(color: c.highlight, offset: const Offset(5, 5)),
                ],
              ),
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  backgroundColor: c.inverse,
                  foregroundColor: c.onInverse,
                  side: BorderSide(color: c.onInverse, width: 1.5),
                ),
                onPressed: create,
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Yeni buluşma oluştur'),
              ),
            ),
            const SizedBox(height: 5),
          ],
        ],
      ),
    );
  }
}

/// The book ahead in the vote; opens Plan.
class _LeaderRow extends StatelessWidget {
  const _LeaderRow({required this.leader, required this.onTap});

  final PlanItem leader;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = KoruColors.of(context);
    final text = Theme.of(context).textTheme;
    return InkWell(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: c.border)),
        ),
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            BookThumb(
              url: leader.book.coverUrl,
              title: leader.book.title,
              width: 36,
              height: 52,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(leader.book.title, style: text.titleMedium),
                  Text(leader.book.author, style: text.bodySmall),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '${leader.votes} oy',
              style: text.labelMedium?.copyWith(color: c.accentText),
            ),
            Icon(Icons.chevron_right, color: c.muted),
          ],
        ),
      ),
    );
  }
}
