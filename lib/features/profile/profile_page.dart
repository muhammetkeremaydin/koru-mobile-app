import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../app/routes.dart';
import '../../app/session_controller.dart';
import '../../core/widgets/widgets.dart';
import '../../data/models/models.dart';

/// 09 · Profil. Step 5 adds "Okuduklarım" and "Buluşmalarım".
class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  Future<void> _addBook(BuildContext context) async {
    final book = await context.push<Book>(Routes.addBook);
    if (book == null || !context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('«${book.title}» okuduklarına eklendi.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionController>();
    return Scaffold(
      appBar: KoruAppBar(subtitle: session.groupName),
      body: ScreenPlaceholder(
        label: '09 · Profil',
        title: 'Okuduklarım ve buluşmalarım',
        description: 'Okuduğun kitaplar, gittiğin buluşmalar ve '
            'istatistiklerin burada olacak (5. adım).',
        actions: [
          KoruOutlinedButton(
            label: 'Okuduğum kitabı ekle',
            icon: Icons.add,
            onPressed: () => _addBook(context),
          ),
          KoruOutlinedButton(
            label: 'Grubu değiştir',
            onPressed: () => context.go(Routes.groups),
          ),
          KoruOutlinedButton(
            label: 'Stil rehberi',
            onPressed: () => context.push(Routes.styleGuide),
          ),
          KoruOutlinedButton(
            label: 'Çıkış yap',
            icon: Icons.logout,
            shadow: false,
            onPressed: session.signOut,
          ),
        ],
      ),
    );
  }
}
