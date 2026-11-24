import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/session_controller.dart';
import '../../core/theme/koru_colors.dart';
import '../../core/widgets/widgets.dart';

/// 01 · Giriş. The fields are not checked yet: Firebase Auth arrives in
/// step 6. "Giriş yap" signs in and the router opens the group picker.
class LoginPage extends StatelessWidget {
  const LoginPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = KoruColors.of(context);
    final text = Theme.of(context).textTheme;
    return Scaffold(
      body: NotebookPaper(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(28, 56, 24, 32),
            children: [
              Text('Koru', style: text.displayLarge),
              const SizedBox(height: 6),
              Text(
                'Kitap kulübünün defteri',
                style: text.bodyLarge?.copyWith(color: c.muted),
              ),
              const SizedBox(height: 40),
              const KoruTextField(
                label: 'E-posta',
                hint: 'efe@ornek.com',
                icon: Icons.mail_outline,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
              ),
              const SizedBox(height: 16),
              const KoruTextField(
                label: 'Şifre',
                icon: Icons.lock_outline,
                obscureText: true,
                textInputAction: TextInputAction.done,
              ),
              const SizedBox(height: 28),
              KoruPrimaryButton(
                label: 'Giriş yap',
                onPressed: () => context.read<SessionController>().signIn(),
              ),
              const SizedBox(height: 16),
              Text(
                'Şimdilik her giriş kabul ediliyor; gerçek hesaplar '
                'Firebase bağlanınca gelecek.',
                style: text.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
