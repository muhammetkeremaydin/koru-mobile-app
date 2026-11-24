import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../app/routes.dart';
import '../../app/session_controller.dart';
import '../../core/widgets/widgets.dart';

/// 04 · Buluşmalar. Step 3 lists past meetings with search.
class MeetingsPage extends StatelessWidget {
  const MeetingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final group = context.watch<SessionController>().groupName;
    return Scaffold(
      appBar: KoruAppBar(subtitle: group),
      body: ScreenPlaceholder(
        label: '04 · Buluşmalar',
        title: 'Önceki buluşmalar',
        description: 'Geçmiş buluşmalar ve arama burada olacak; liste '
            'telefondaki veritabanından gelecek (3. adım).',
        actions: [
          KoruOutlinedButton(
            label: 'Buluşmayı aç',
            onPressed: () => context.go(Routes.meeting('demo-m1')),
          ),
        ],
      ),
    );
  }
}
