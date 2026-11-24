import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../app/routes.dart';
import '../../app/session_controller.dart';
import '../../core/widgets/widgets.dart';

/// 09 · Profil. Step 5 adds "Okuduklarım" and "Buluşmalarım".
class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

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
            onPressed: () => context.go(Routes.addBook),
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
