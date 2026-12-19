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
import 'meeting_detail_view_model.dart';
import 'widgets/meeting_widgets.dart';

/// 05 · Buluşma detayı, opened inside the Buluşmalar tab.
class MeetingDetailPage extends StatelessWidget {
  const MeetingDetailPage({super.key, required this.meetingId});

  final String meetingId;

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionController>();
    final uid = session.uid;
    return Scaffold(
      appBar: KoruAppBar(subtitle: session.groupName),
      body: uid == null
          ? const SizedBox.shrink()
          : ChangeNotifierProvider(
              key: ValueKey('$uid/$meetingId'),
              create: (context) => MeetingDetailViewModel(
                store: context.read<LocalStore>(),
                sync: context.read<DataSync>(),
                uid: uid,
                meetingId: meetingId,
              )..load(),
              child: const _DetailBody(),
            ),
    );
  }
}

class _DetailBody extends StatelessWidget {
  const _DetailBody();

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<MeetingDetailViewModel>();
    return LoadStateView(
      viewModel: vm,
      builder: (context) {
        final item = vm.item;
        if (item == null) {
          return ScreenPlaceholder(
            label: 'Buluşma',
            title: 'Buluşma bulunamadı',
            description: 'Bu buluşma silinmiş ya da başka bir gruba ait '
                'olabilir.',
            actions: [
              KoruOutlinedButton(
                label: 'Buluşmalara dön',
                onPressed: () => context.go(Routes.meetings),
              ),
            ],
          );
        }
        return _DetailContent(item: item, vm: vm);
      },
    );
  }
}

class _DetailContent extends StatelessWidget {
  const _DetailContent({required this.item, required this.vm});

  final MeetingHistoryItem item;
  final MeetingDetailViewModel vm;

  String _pastAnswer() => switch (item.coming) {
        true => 'Geleceğini söylemiştin.',
        false => 'Gelemeyeceğini söylemiştin.',
        null => 'Bu buluşmaya cevap vermemiştin.',
      };

  Future<void> _confirmCancel(BuildContext context) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Buluşma iptal edilsin mi?'),
        content: const Text(
          'Buluşma listeden kalkar ve kimse cevap veremez. Bu geri alınamaz.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialog).pop(false),
            child: const Text('Vazgeç'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialog).pop(true),
            child: const Text('İptal et'),
          ),
        ],
      ),
    );
    if (yes == true) await vm.cancel();
  }

  @override
  Widget build(BuildContext context) {
    final c = KoruColors.of(context);
    final text = Theme.of(context).textTheme;
    final m = item.meeting;
    final now = DateTime.now();
    final chapters = m.chapterRange;
    final ratings = myRatingsLabel(item);
    return NotebookPaper(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(28, 24, 20, 32),
        children: [
          // Sideways: the book and the details on the left, who is coming
          // and what to do on the right.
          TwoPane(
            startFlex: 6,
            endFlex: 5,
            start: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: HighlightLabel(meetingStatusLabel(m, now)),
                ),
                const SizedBox(height: 16),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    BookThumb(
                      url: item.book.coverUrl,
                      title: item.book.title,
                      width: 92,
                      height: 136,
                      semanticLabel: '${item.book.title} kapağı',
                    ),
                    const SizedBox(width: 18),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.book.title,
                            // A smaller title in the narrower column of
                            // the sideways layout, so long titles do not
                            // break in the middle of a word.
                            style: context.isLandscape
                                ? text.headlineSmall
                                : text.headlineMedium,
                          ),
                          const SizedBox(height: 4),
                          Text(item.book.author, style: text.bodyLarge),
                          if (item.book.pages != null)
                            Text('${item.book.pages} sayfa',
                                style: text.bodySmall),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                const InkRule(),
                const SizedBox(height: 8),
                InfoLine(
                  icon: Icons.event_outlined,
                  text: '${formatDay(m.date)} · ${formatTime(m.date)}'
                      '  (${relativeDay(m.date, now)})',
                ),
                InfoLine(icon: Icons.place_outlined, text: m.location),
                if (chapters != null)
                  InfoLine(icon: Icons.bookmark_outline, text: chapters),
                if (ratings != null)
                  InfoLine(
                      icon: Icons.star_outline, text: 'Puanların: $ratings'),
              ],
            ),
            end: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(height: context.isLandscape ? 40 : 28),
                if (vm.canAnswer) ...[
                  AttendeeLine(people: vm.attendees, uid: vm.uid),
                  const SizedBox(height: 16),
                  RsvpControl(
                    coming: item.coming,
                    onAnswer: (coming) => vm.answer(coming: coming),
                  ),
                ] else
                  Text(
                    m.status == MeetingStatus.cancelled
                        ? 'Bu buluşma iptal edildi.'
                        : _pastAnswer(),
                    style: text.bodyLarge?.copyWith(color: c.muted),
                  ),
                if (vm.canReview) ...[
                  const SizedBox(height: 16),
                  KoruOutlinedButton(
                    label: ratings == null
                        ? 'Değerlendirmeni ekle'
                        : 'Değerlendirmeni düzenle',
                    icon: Icons.edit_outlined,
                    onPressed: () => context.go(Routes.review(m.id)),
                  ),
                ],
                if (vm.canMarkDone) ...[
                  const SizedBox(height: 12),
                  KoruOutlinedButton(
                    label: 'Buluşma yapıldı',
                    icon: Icons.done_all,
                    shadow: false,
                    onPressed: vm.markDone,
                  ),
                ],
                if (vm.canCancel) ...[
                  const SizedBox(height: 12),
                  Center(
                    child: TextButton(
                      style: TextButton.styleFrom(foregroundColor: c.danger),
                      onPressed: () => _confirmCancel(context),
                      child: const Text('Buluşmayı iptal et'),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
