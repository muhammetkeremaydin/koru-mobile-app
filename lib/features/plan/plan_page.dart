import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../app/routes.dart';
import '../../app/session_controller.dart';
import '../../core/widgets/widgets.dart';
import '../../data/models/models.dart';

/// 07 · Plan: voting on the next book. The list and the votes live in
/// Firestore and come with step 6; "Kitap öner" (08) already works.
class PlanPage extends StatelessWidget {
  const PlanPage({super.key});

  Future<void> _suggest(BuildContext context) async {
    final book = await context.push<Book>(Routes.suggestBook);
    if (book == null || !context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('«${book.title}» plana önerildi.')),
    );
  }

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
            onPressed: () => _suggest(context),
          ),
        ],
      ),
    );
  }
}
