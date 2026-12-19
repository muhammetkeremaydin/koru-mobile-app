import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../app/data_sync.dart';
import '../../app/routes.dart';
import '../../app/session_controller.dart';
import '../../app/watch/watch_bridge.dart';
import '../../core/format/numbers.dart';
import '../../core/widgets/widgets.dart';
import '../../data/local/local_store.dart';
import '../../data/models/models.dart';
import '../common/load_state_view.dart';
import '../common/role_label.dart';
import '../meetings/widgets/meeting_widgets.dart';
import 'profile_view_model.dart';
import 'widgets/profile_widgets.dart';
import 'widgets/watch_status_sheet.dart';

/// 09 · Profil: "Okuduklarım" and "Buluşmalarım" under the member's
/// numbers. The account menu holds club change, style guide and sign out.
class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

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
              create: (context) => ProfileViewModel(
                store: context.read<LocalStore>(),
                sync: context.read<DataSync>(),
                uid: uid,
                groupId: groupId,
              )..load(),
              child: const _ProfileBody(),
            ),
    );
  }
}

enum _AccountAction { changeGroup, watch, styleGuide, signOut }

class _ProfileBody extends StatelessWidget {
  const _ProfileBody();

  Future<void> _addBook(BuildContext context) async {
    final book = await context.push<Book>(Routes.addBook);
    if (book == null || !context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('«${book.title}» okuduklarına eklendi.')),
    );
  }

  Future<void> _openAccountMenu(BuildContext context) async {
    final watch = context.read<WatchBridge?>();
    final action = await showKoruSheet<_AccountAction>(
      context: context,
      useRootNavigator: true,
      builder: (sheet) {
        Widget tile(IconData icon, String label, _AccountAction value) =>
            ListTile(
              leading: Icon(icon),
              title: Text(label),
              onTap: () => Navigator.of(sheet).pop(value),
            );
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              tile(Icons.groups_outlined, 'Grubu değiştir',
                  _AccountAction.changeGroup),
              if (watch != null)
                tile(Icons.watch_outlined, 'Apple Watch', _AccountAction.watch),
              tile(Icons.palette_outlined, 'Stil rehberi',
                  _AccountAction.styleGuide),
              tile(Icons.logout, 'Çıkış yap', _AccountAction.signOut),
            ],
          ),
        );
      },
    );
    if (action == null || !context.mounted) return;
    switch (action) {
      case _AccountAction.changeGroup:
        context.go(Routes.groups);
      case _AccountAction.watch:
        if (watch == null) return;
        watch.refreshStatus();
        await showKoruSheet<void>(
          context: context,
          useRootNavigator: true,
          builder: (_) => WatchStatusSheet(watch: watch),
        );
      case _AccountAction.styleGuide:
        context.push(Routes.styleGuide);
      case _AccountAction.signOut:
        context.read<SessionController>().signOut();
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ProfileViewModel>();
    final session = context.watch<SessionController>();
    return LoadStateView(
      viewModel: vm,
      builder: (context) {
        final stats = vm.stats;
        final role = vm.role;
        final summary = <Widget>[
          ProfileHeader(
            name: session.displayName ?? '',
            group: session.groupName ?? '',
            role: role == null ? null : roleLabel(role),
            onAccount: () => _openAccountMenu(context),
          ),
          const SizedBox(height: 18),
          const InkRule(),
          StatsRow(
            values: [
              ('${stats?.attended ?? 0}', 'Buluşma'),
              ('${stats?.booksFinished ?? 0}', 'Kitap'),
              (formatRating(stats?.averageBookRating), 'Ort. puan'),
            ],
          ),
        ];
        final lists = <Widget>[
          KoruSegmented<ProfileTab>(
            segments: const [
              KoruSegment(ProfileTab.books, 'Okuduklarım'),
              KoruSegment(ProfileTab.meetings, 'Buluşmalarım'),
            ],
            selected: vm.tab,
            onChanged: vm.setTab,
          ),
          const SizedBox(height: 10),
          ...switch (vm.tab) {
            ProfileTab.books => _books(context, vm),
            ProfileTab.meetings => _meetings(context, vm),
          },
        ];
        return NotebookPaper(
          child: LayoutBuilder(
            builder: (context, box) {
              // Sideways: who you are stays on the left while the shelf
              // or the meetings scroll on the right.
              if (context.showsTwoPanes(box.maxWidth)) {
                return TwoPaneLists(
                  start: summary,
                  end: lists,
                  startFlex: 4,
                );
              }
              return ListView(
                padding: const EdgeInsets.fromLTRB(28, 24, 20, 32),
                children: [
                  ...summary,
                  const SizedBox(height: 14),
                  ...lists,
                ],
              );
            },
          ),
        );
      },
    );
  }

  List<Widget> _books(BuildContext context, ProfileViewModel vm) {
    final text = Theme.of(context).textTheme;
    return [
      Row(
        children: [
          Expanded(
            child: Text(
              '${vm.shelf.length} kitap · ${vm.personalCount} tanesi '
              'kulüp dışı',
              style: text.bodySmall,
            ),
          ),
          const SizedBox(width: 8),
          KoruOutlinedButton(
            label: 'Kitap ekle',
            icon: Icons.add,
            expand: false,
            shadow: false,
            onPressed: () => _addBook(context),
          ),
        ],
      ),
      const SizedBox(height: 10),
      const InkRule(),
      if (vm.shelf.isEmpty)
        _EmptyNote(
          'Rafın boş. Bir buluşmayı değerlendir ya da kendi okuduğun bir '
          'kitabı ekle.',
          style: text.bodyLarge,
        )
      else
        for (final item in vm.shelf)
          ShelfRow(key: ValueKey(item.book.id), item: item),
    ];
  }

  List<Widget> _meetings(BuildContext context, ProfileViewModel vm) {
    final text = Theme.of(context).textTheme;
    final average = formatRating(vm.stats?.averageMeetingRating);
    return [
      Text(
        '${vm.meetings.length} buluşma · ort. buluşma puanın $average',
        style: text.bodySmall,
      ),
      const SizedBox(height: 10),
      const InkRule(),
      if (vm.meetings.isEmpty)
        _EmptyNote(
          'Henüz bir buluşmaya katılmadın.',
          style: text.bodyLarge,
        )
      else
        for (final item in vm.meetings)
          MeetingRow(
            key: ValueKey(item.meeting.id),
            item: item,
            onTap: () => context.go(Routes.meeting(item.meeting.id)),
          ),
    ];
  }
}

class _EmptyNote extends StatelessWidget {
  const _EmptyNote(this.message, {this.style});

  final String message;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Text(message, style: style),
    );
  }
}
