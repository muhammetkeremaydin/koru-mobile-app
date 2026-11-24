import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../app/routes.dart';
import '../../app/session_controller.dart';
import '../../core/theme/koru_colors.dart';
import '../../core/widgets/widgets.dart';

/// 02 · Grup seçimi. Demo clubs until groups come from Firestore.
class GroupSelectPage extends StatelessWidget {
  const GroupSelectPage({super.key});

  static const List<(String, String, int)> demoGroups = [
    ('demo-moda', 'Moda Okurları', 5),
    ('demo-ytu', 'YTÜ Kitap Kulübü', 8),
    ('demo-pazar', 'Pazar Kahvesi Okurları', 6),
  ];

  @override
  Widget build(BuildContext context) {
    final c = KoruColors.of(context);
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: const KoruAppBar(),
      body: NotebookPaper(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(28, 24, 20, 32),
          children: [
            const Align(
              alignment: Alignment.centerLeft,
              child: HighlightLabel('02 · Grup seçimi'),
            ),
            const SizedBox(height: 12),
            Text('Grubunu seç', style: text.headlineMedium),
            const SizedBox(height: 16),
            for (final (id, name, members) in demoGroups) ...[
              Material(
                color: c.surface,
                shape: RoundedRectangleBorder(
                  borderRadius: const BorderRadius.all(Radius.circular(6)),
                  side: BorderSide(color: c.ink, width: 1.5),
                ),
                child: ListTile(
                  minVerticalPadding: 14,
                  title: Text(name, style: text.titleMedium),
                  subtitle: Text('$members üye', style: text.bodySmall),
                  trailing: Icon(Icons.chevron_right, color: c.muted),
                  onTap: () {
                    context.read<SessionController>().chooseGroup(id, name);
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
                onPressed: () => context.read<SessionController>().signOut(),
                child: const Text('Çıkış yap'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
