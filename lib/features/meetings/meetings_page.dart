import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../app/data_sync.dart';
import '../../app/routes.dart';
import '../../app/session_controller.dart';
import '../../app/view_model.dart';
import '../../core/widgets/widgets.dart';
import '../../data/local/local_store.dart';
import '../common/load_state_view.dart';
import 'meetings_view_model.dart';
import 'widgets/meeting_widgets.dart';

/// 04 · Buluşmalar: what is coming and what the club has read, searchable.
/// The list is read from the phone, so it works offline.
class MeetingsPage extends StatelessWidget {
  const MeetingsPage({super.key});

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
              create: (context) => MeetingsViewModel(
                store: context.read<LocalStore>(),
                sync: context.read<DataSync>(),
                uid: uid,
                groupId: groupId,
              )..load(),
              child: const _MeetingsBody(),
            ),
    );
  }
}

class _MeetingsBody extends StatelessWidget {
  const _MeetingsBody();

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<MeetingsViewModel>();
    final text = Theme.of(context).textTheme;
    return NotebookPaper(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(28, 20, 20, 32),
        children: [
          KoruTextField(
            hint: 'Kitap, yazar ya da yer ara',
            icon: Icons.search,
            textInputAction: TextInputAction.search,
            onChanged: vm.search,
          ),
          const SizedBox(height: 20),
          if (vm.state == LoadState.ready) ...[
            if (!vm.isSearching && vm.upcoming.isNotEmpty) ...[
              const Align(
                alignment: Alignment.centerLeft,
                child: HighlightLabel('Yaklaşan'),
              ),
              const SizedBox(height: 4),
              for (final item in vm.upcoming)
                MeetingRow(
                  item: item,
                  onTap: () => context.go(Routes.meeting(item.meeting.id)),
                ),
              const SizedBox(height: 24),
            ],
            const Align(
              alignment: Alignment.centerLeft,
              child: HighlightLabel('Önceki buluşmalar'),
            ),
            const SizedBox(height: 4),
            if (vm.past.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(
                  vm.isSearching
                      ? '"${vm.query.trim()}" için sonuç yok.'
                      : 'Henüz geçmiş buluşma yok.',
                  style: text.bodyLarge,
                ),
              ),
            for (final item in vm.past)
              MeetingRow(
                item: item,
                onTap: () => context.go(Routes.meeting(item.meeting.id)),
              ),
          ] else
            SizedBox(
              height: 240,
              child: LoadStateView(
                viewModel: vm,
                builder: (_) => const SizedBox.shrink(),
              ),
            ),
        ],
      ),
    );
  }
}
