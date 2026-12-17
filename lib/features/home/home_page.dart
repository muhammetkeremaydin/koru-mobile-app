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
import '../meetings/widgets/meeting_widgets.dart';
import 'home_view_model.dart';

/// 03 · Ana sayfa: the next meeting first, with "Geliyorum" one tap away.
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
        return NotebookPaper(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(28, 24, 20, 32),
            children: [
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
                  onOpen: () => context.go(Routes.meeting(next.meeting.id)),
                  onAnswer: (coming) => vm.answerNext(coming: coming),
                ),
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
            ],
          ),
        );
      },
    );
  }
}

class _NextMeetingCard extends StatelessWidget {
  const _NextMeetingCard({
    required this.item,
    required this.onOpen,
    required this.onAnswer,
  });

  final MeetingHistoryItem item;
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
            RsvpControl(coming: item.coming, onAnswer: onAnswer),
          ],
        ),
      ),
    );
  }
}
