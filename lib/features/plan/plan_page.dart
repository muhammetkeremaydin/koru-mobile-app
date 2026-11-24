import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../app/routes.dart';
import '../../app/session_controller.dart';
import '../../core/widgets/widgets.dart';

/// 07 · Plan: voting on the next book.
class PlanPage extends StatelessWidget {
  const PlanPage({super.key});

  @override
  Widget build(BuildContext context) {
    final group = context.watch<SessionController>().groupName;
    return Scaffold(
      appBar: KoruAppBar(subtitle: group),
      body: ScreenPlaceholder(
        label: '07 · Plan',
        title: 'Sıradaki kitap',
        description: 'Önerilen kitaplar ve oylama burada olacak; herkesin '
            'tek oyu var.',
        actions: [
          KoruOutlinedButton(
            label: 'Kitap öner',
            icon: Icons.add,
            onPressed: () => context.go(Routes.suggestBook),
          ),
        ],
      ),
    );
  }
}
