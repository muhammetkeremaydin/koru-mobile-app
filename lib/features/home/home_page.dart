import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../app/routes.dart';
import '../../app/session_controller.dart';
import '../../core/widgets/widgets.dart';

/// 03 · Ana sayfa. Step 3 fills it with the next meeting from the database.
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final group = context.watch<SessionController>().groupName;
    return Scaffold(
      appBar: KoruAppBar(subtitle: group),
      body: ScreenPlaceholder(
        label: '03 · Ana sayfa',
        title: 'Sıradaki buluşma',
        description: 'Kitap, tarih, yer ve kaç kişinin geldiği burada '
            'görünecek (3. adım).',
        actions: [
          KoruPrimaryButton(
            label: 'Buluşmayı aç',
            onPressed: () => context.go(Routes.meeting('demo-m4')),
          ),
        ],
      ),
    );
  }
}
