import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show FilteringTextInputFormatter;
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
import 'review_view_model.dart';

/// 06 · Değerlendir, full screen over the tabs: "Kitap" and "Buluşma" are
/// rated on their own tabs and saved separately.
class ReviewPage extends StatelessWidget {
  const ReviewPage({super.key, required this.meetingId});

  final String meetingId;

  @override
  Widget build(BuildContext context) {
    final uid = context.watch<SessionController>().uid;
    return Scaffold(
      appBar: const KoruAppBar(title: 'Değerlendir', showThemeToggle: false),
      body: uid == null
          ? const SizedBox.shrink()
          : ChangeNotifierProvider(
              key: ValueKey('$uid/$meetingId'),
              create: (context) => ReviewViewModel(
                store: context.read<LocalStore>(),
                sync: context.read<DataSync>(),
                uid: uid,
                meetingId: meetingId,
              )..load(),
              child: const _ReviewBody(),
            ),
    );
  }
}

class _ReviewBody extends StatelessWidget {
  const _ReviewBody();

  Future<void> _saveBook(BuildContext context, ReviewViewModel vm) async {
    if (!await vm.saveBook() || !context.mounted) return;
    _finish(
      context,
      vm,
      'Kitap değerlendirmen kaydedildi.',
      next: vm.meetingDone ? null : ReviewTab.meeting,
    );
  }

  Future<void> _saveMeeting(BuildContext context, ReviewViewModel vm) async {
    final sent = vm.canRateMeeting;
    if (!await vm.saveMeeting() || !context.mounted) return;
    _finish(
      context,
      vm,
      sent ? 'Buluşma değerlendirmen kaydedildi.' : 'Notun kaydedildi.',
      next: sent && !vm.bookDone ? ReviewTab.book : null,
    );
  }

  /// Says what was saved, then opens the tab that is still empty or goes
  /// back to the meeting.
  void _finish(
    BuildContext context,
    ReviewViewModel vm,
    String message, {
    ReviewTab? next,
  }) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
    if (next != null) {
      vm.setTab(next);
    } else if (context.canPop()) {
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ReviewViewModel>();
    return LoadStateView(
      viewModel: vm,
      builder: (context) {
        final item = vm.item;
        if (item == null || !vm.canReview) {
          return ScreenPlaceholder(
            label: 'Değerlendir',
            title: 'Bu buluşma değerlendirilemiyor',
            description: 'Buluşma iptal edilmiş ya da silinmiş olabilir.',
            actions: [
              KoruOutlinedButton(
                label: 'Buluşmalara dön',
                onPressed: () => context.go(Routes.meetings),
              ),
            ],
          );
        }
        final tabContent = switch (vm.tab) {
          ReviewTab.book => _BookTab(
              key: const ValueKey(ReviewTab.book),
              vm: vm,
              book: item.book,
              onSave: () => _saveBook(context, vm),
            ),
          ReviewTab.meeting => _MeetingTab(
              key: const ValueKey(ReviewTab.meeting),
              vm: vm,
              item: item,
              onSave: () => _saveMeeting(context, vm),
            ),
        };
        return NotebookPaper(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(28, 24, 20, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Header(item: item),
                const SizedBox(height: 20),
                KoruSegmented<ReviewTab>(
                  segments: const [
                    KoruSegment(ReviewTab.book, 'Kitap'),
                    KoruSegment(ReviewTab.meeting, 'Buluşma'),
                  ],
                  selected: vm.tab,
                  onChanged: vm.setTab,
                ),
                const SizedBox(height: 20),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  layoutBuilder: (current, previous) => Stack(
                    alignment: Alignment.topCenter,
                    children: [...previous, if (current != null) current],
                  ),
                  child: tabContent,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Which meeting and which book.
class _Header extends StatelessWidget {
  const _Header({required this.item});

  final MeetingHistoryItem item;

  @override
  Widget build(BuildContext context) {
    final c = KoruColors.of(context);
    final text = Theme.of(context).textTheme;
    final book = item.book;
    final pages = book.pages;
    final muted = text.bodyMedium?.copyWith(color: c.muted);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        HighlightLabel(
          '${formatDay(item.meeting.date)} · ${item.meeting.location}',
        ),
        const SizedBox(height: 16),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            BookThumb(
              url: book.coverUrl,
              title: book.title,
              semanticLabel: '${book.title} kapağı',
            ),
            const SizedBox(width: 18),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(book.title, style: text.headlineSmall),
                  const SizedBox(height: 4),
                  Text(
                    pages == null
                        ? book.author
                        : '${book.author} · $pages sayfa',
                    style: muted,
                  ),
                  Text('Kitabı ve buluşmayı ayrı puanla.', style: muted),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        label,
        style: Theme.of(context)
            .textTheme
            .labelMedium
            ?.copyWith(color: KoruColors.of(context).muted),
      ),
    );
  }
}

/// What is wrong with the form, then the save button.
class _SaveArea extends StatelessWidget {
  const _SaveArea({
    required this.vm,
    required this.hint,
    required this.label,
    required this.onSave,
  });

  final ReviewViewModel vm;
  final String hint;
  final String label;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final c = KoruColors.of(context);
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final p in vm.problems)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(p, style: text.bodyMedium?.copyWith(color: c.danger)),
          ),
        Text(hint, style: text.bodySmall),
        const SizedBox(height: 16),
        KoruPrimaryButton(label: label, onPressed: vm.saving ? null : onSave),
      ],
    );
  }
}

/// 06 · Kitap: reading status, page, rating and comment.
class _BookTab extends StatelessWidget {
  const _BookTab({
    super.key,
    required this.vm,
    required this.book,
    required this.onSave,
  });

  final ReviewViewModel vm;
  final Book book;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final c = KoruColors.of(context);
    final text = Theme.of(context).textTheme;
    final finished = vm.status == ReadingStatus.finished;
    final pages = book.pages;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _FieldLabel('Okuma durumu'),
        KoruSegmented<ReadingStatus>(
          segments: const [
            KoruSegment(ReadingStatus.reading, 'Okuyorum'),
            KoruSegment(ReadingStatus.finished, 'Bitirdim'),
            KoruSegment(ReadingStatus.abandoned, 'Bıraktım'),
          ],
          selected: vm.status,
          onChanged: vm.setStatus,
        ),
        if (!finished) ...[
          const SizedBox(height: 16),
          const _FieldLabel('Kaldığın sayfa'),
          Row(
            children: [
              SizedBox(
                width: 120,
                child: KoruTextField(
                  controller: vm.currentPageController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  onChanged: (_) => vm.pageChanged(),
                ),
              ),
              if (pages != null) ...[
                const SizedBox(width: 10),
                Text(
                  '/ $pages',
                  style: text.bodyLarge?.copyWith(color: c.muted),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: LinearProgressIndicator(
                    value: vm.progress,
                    minHeight: 6,
                    color: c.primary,
                    backgroundColor: c.border,
                  ),
                ),
              ],
            ],
          ),
        ],
        const SizedBox(height: 20),
        _FieldLabel(finished
            ? 'Kitap puanı (1–10)'
            : 'Kitap puanı (1–10, isteğe bağlı)'),
        RatingGrid(value: vm.bookRating, onChanged: vm.setBookRating),
        const SizedBox(height: 20),
        KoruTextField(
          label: 'Kitap hakkında yorum (isteğe bağlı)',
          controller: vm.bookCommentController,
          maxLines: 4,
          minLines: 2,
          textCapitalization: TextCapitalization.sentences,
        ),
        const SizedBox(height: 16),
        _SaveArea(
          vm: vm,
          hint: 'Bu puan profilindeki “Okuduklarım” listesine eklenir.',
          label: 'Kaydet',
          onSave: onSave,
        ),
      ],
    );
  }
}

/// 06b · Buluşma: how the evening went. Before the meeting only a note.
class _MeetingTab extends StatelessWidget {
  const _MeetingTab({
    super.key,
    required this.vm,
    required this.item,
    required this.onSave,
  });

  final ReviewViewModel vm;
  final MeetingHistoryItem item;
  final VoidCallback onSave;

  (IconData, String, String) _info() {
    if (!vm.canRateMeeting) {
      return (
        Icons.schedule,
        'Buluşma henüz olmadı',
        'Şimdilik not alabilirsin; puan buluşmadan sonra açılır.',
      );
    }
    return switch (item.coming) {
      true => (
          Icons.check,
          'Buluşmaya katıldın',
          'Geleceğini söylemiştin.',
        ),
      false => (
          Icons.event_busy_outlined,
          'Gelemeyeceğini söylemiştin',
          'Yine de geldiysen puan verebilirsin.',
        ),
      null => (
          Icons.help_outline,
          'Cevap vermemiştin',
          'Buluşmaya geldiysen puan verebilirsin.',
        ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final c = KoruColors.of(context);
    final text = Theme.of(context).textTheme;
    final canRate = vm.canRateMeeting;
    final (icon, title, subtitle) = _info();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: c.surface,
            border: Border.all(color: c.border),
            borderRadius: const BorderRadius.all(Radius.circular(4)),
          ),
          child: Row(
            children: [
              Icon(icon, color: c.primary),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: text.titleSmall),
                    Text(subtitle, style: text.bodySmall),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (canRate) ...[
          const SizedBox(height: 20),
          const _FieldLabel('Buluşma puanı (1–10)'),
          RatingGrid(value: vm.meetingRating, onChanged: vm.setMeetingRating),
        ],
        const SizedBox(height: 20),
        KoruTextField(
          label: canRate
              ? 'Buluşma hakkında yorum (isteğe bağlı)'
              : 'Buluşma için notun',
          controller: vm.meetingCommentController,
          maxLines: 4,
          minLines: 2,
          textCapitalization: TextCapitalization.sentences,
        ),
        const SizedBox(height: 16),
        _SaveArea(
          vm: vm,
          hint: canRate
              ? 'Puanın buluşma geçmişinde kitabın yanında görünür.'
              : 'Notun taslak olarak sadece bu telefonda kalır.',
          label: canRate ? 'Kaydet' : 'Notu kaydet',
          onSave: onSave,
        ),
      ],
    );
  }
}
