import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/routes.dart';
import '../../core/widgets/widgets.dart';

/// Shown for a link that matches no screen.
class NotFoundPage extends StatelessWidget {
  const NotFoundPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const KoruAppBar(showThemeToggle: false),
      body: ScreenPlaceholder(
        label: 'Bulunamadı',
        title: 'Sayfa bulunamadı',
        description: 'Bu bağlantı uygulamadaki bir ekrana karşılık gelmiyor.',
        actions: [
          KoruPrimaryButton(
            label: 'Ana sayfaya dön',
            onPressed: () => context.go(Routes.home),
          ),
        ],
      ),
    );
  }
}
