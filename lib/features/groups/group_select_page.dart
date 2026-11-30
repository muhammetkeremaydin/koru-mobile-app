import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../app/routes.dart';
import '../../app/session_controller.dart';
import '../../core/theme/koru_colors.dart';
import '../../core/widgets/widgets.dart';
import '../../data/local/local_store.dart';
import '../../data/models/models.dart';

/// 02 · Grup seçimi: the clubs of the signed-in account, read from the
/// phone. A small screen with one read, so a FutureBuilder is enough here
/// instead of a ViewModel.
class GroupSelectPage extends StatefulWidget {
  const GroupSelectPage({super.key});

  @override
  State<GroupSelectPage> createState() => _GroupSelectPageState();
}

class _GroupSelectPageState extends State<GroupSelectPage> {
  Future<List<Membership>>? _groups;
  String? _uid;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Provider.of instead of watch/read: these two are meant for build
    // and callbacks, Provider.of is the documented way in this method.
    final uid = Provider.of<SessionController>(context).uid;
    if (uid != _uid) {
      _uid = uid;
      _groups = uid == null
          ? Future.value(const <Membership>[])
          : Provider.of<LocalStore>(context, listen: false).groupsOf(uid);
    }
  }

  void _retry() {
    final uid = _uid;
    if (uid == null) return;
    setState(() => _groups = context.read<LocalStore>().groupsOf(uid));
  }

  static String roleLabel(GroupRole role) => switch (role) {
        GroupRole.owner => 'Kurucu',
        GroupRole.admin => 'Yönetici',
        GroupRole.member => 'Üye',
      };

  @override
  Widget build(BuildContext context) {
    final c = KoruColors.of(context);
    final text = Theme.of(context).textTheme;
    final name = context.watch<SessionController>().displayName;
    return Scaffold(
      appBar: const KoruAppBar(),
      body: NotebookPaper(
        child: FutureBuilder<List<Membership>>(
          future: _groups,
          builder: (context, snapshot) {
            final groups = snapshot.data;
            return ListView(
              padding: const EdgeInsets.fromLTRB(28, 24, 20, 32),
              children: [
                const Align(
                  alignment: Alignment.centerLeft,
                  child: HighlightLabel('02 · Grup seçimi'),
                ),
                const SizedBox(height: 12),
                Text(
                  name == null ? 'Grubunu seç' : 'Merhaba $name, grubunu seç',
                  style: text.headlineMedium,
                ),
                const SizedBox(height: 16),
                if (snapshot.hasError) ...[
                  Text('Gruplar okunamadı.', style: text.bodyLarge),
                  const SizedBox(height: 12),
                  KoruOutlinedButton(label: 'Tekrar dene', onPressed: _retry),
                ] else if (groups == null)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (groups.isEmpty)
                  Text(
                    'Henüz bir gruba üye değilsin.',
                    style: text.bodyLarge,
                  )
                else
                  for (final m in groups) ...[
                    Material(
                      color: c.surface,
                      shape: RoundedRectangleBorder(
                        borderRadius: const BorderRadius.all(Radius.circular(6)),
                        side: BorderSide(color: c.ink, width: 1.5),
                      ),
                      child: ListTile(
                        minVerticalPadding: 14,
                        title: Text(m.group.name, style: text.titleMedium),
                        subtitle: Text(roleLabel(m.role), style: text.bodySmall),
                        trailing: Icon(Icons.chevron_right, color: c.muted),
                        onTap: () {
                          context
                              .read<SessionController>()
                              .chooseGroup(m.group.id, m.group.name);
                          context.go(Routes.home);
                        },
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    onPressed: () =>
                        context.read<SessionController>().signOut(),
                    child: const Text('Çıkış yap'),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
