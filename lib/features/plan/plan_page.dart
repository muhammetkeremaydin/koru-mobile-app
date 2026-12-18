import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../app/data_sync.dart';
import '../../app/routes.dart';
import '../../app/session_controller.dart';
import '../../core/theme/koru_colors.dart';
import '../../core/widgets/widgets.dart';
import '../../data/local/local_store.dart';
import '../../data/models/models.dart';
import '../common/load_state_view.dart';
import '../meetings/new_meeting_page.dart';
import 'plan_view_model.dart';
import 'widgets/plan_list.dart';

/// 07 · Plan: suggested books, most voted first, one vote per member.
class PlanPage extends StatelessWidget {
  const PlanPage({super.key});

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
              create: (context) => PlanViewModel(
                store: context.read<LocalStore>(),
                sync: context.read<DataSync>(),
                uid: uid,
                groupId: groupId,
              )..load(),
              child: const _PlanBody(),
            ),
    );
  }
}

enum _PlanAction { scheduleMeeting, remove }

class _PlanBody extends StatelessWidget {
  const _PlanBody();

  Future<void> _suggest(BuildContext context) async {
    final book = await context.push<Book>(Routes.suggestBook);
    if (book == null || !context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('«${book.title}» plana önerildi.')),
    );
  }

  Future<void> _openMenu(
    BuildContext context,
    PlanViewModel vm,
    PlanItem item,
  ) async {
    if (!vm.canRemove(item)) return;
    final action = await showModalBottomSheet<_PlanAction>(
      context: context,
      useRootNavigator: true,
      builder: (sheet) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
              child: Text(
                item.book.title,
                style: Theme.of(sheet).textTheme.titleLarge,
              ),
            ),
            if (vm.canManage)
              ListTile(
                leading: const Icon(Icons.event_outlined),
                title: const Text('Bu kitapla buluşma planla'),
                onTap: () =>
                    Navigator.of(sheet).pop(_PlanAction.scheduleMeeting),
              ),
            ListTile(
              leading: const Icon(Icons.delete_outline),
              title: const Text('Öneriyi kaldır'),
              subtitle: const Text('Verilen oylar da silinir.'),
              onTap: () => Navigator.of(sheet).pop(_PlanAction.remove),
            ),
          ],
        ),
      ),
    );
    if (action == null || !context.mounted) return;
    if (action == _PlanAction.scheduleMeeting) {
      await openNewMeeting(context, planId: item.id);
      return;
    }
    await vm.remove(item);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('«${item.book.title}» plandan kaldırıldı.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<PlanViewModel>();
    final c = KoruColors.of(context);
    final text = Theme.of(context).textTheme;
    return LoadStateView(
      viewModel: vm,
      builder: (context) => NotebookPaper(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(28, 24, 20, 32),
          children: [
            const Align(
              alignment: Alignment.centerLeft,
              child: HighlightLabel('Yol haritası'),
            ),
            const SizedBox(height: 12),
            Text('Sıradaki kitaplar', style: text.displaySmall),
            const SizedBox(height: 6),
            Text(
              'Her üyenin tek oyu var; istediğin zaman değiştirebilirsin.',
              style: text.bodyLarge?.copyWith(color: c.muted),
            ),
            const SizedBox(height: 16),
            KoruOutlinedButton(
              label: 'Kitap öner',
              icon: Icons.add,
              onPressed: () => _suggest(context),
            ),
            const SizedBox(height: 18),
            const InkRule(),
            if (vm.items.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: Text(
                  'Henüz öneri yok. İlk kitabı sen öner.',
                  style: text.bodyLarge,
                ),
              )
            else
              PlanList(
                items: vm.items,
                uid: vm.uid,
                memberCount: vm.memberCount,
                onVote: vm.toggleVote,
                onOpen: (item) => _openMenu(context, vm, item),
              ),
          ],
        ),
      ),
    );
  }
}
