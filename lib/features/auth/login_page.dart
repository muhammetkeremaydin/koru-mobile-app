import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/session_controller.dart';
import '../../core/theme/koru_colors.dart';
import '../../core/widgets/widgets.dart';
import '../../data/local/local_store.dart';

/// 01 · Giriş. The fields are not checked yet: Firebase Auth arrives in
/// step 6. Until then "Giriş yap" opens the demo account on the device and
/// the router moves on to the group picker.
class LoginPage extends StatelessWidget {
  const LoginPage({super.key});

  static const String demoUid = 'demo-efe';

  Future<void> _signIn(BuildContext context) async {
    final store = context.read<LocalStore>();
    final session = context.read<SessionController>();
    final messenger = ScaffoldMessenger.of(context);
    final accounts = await store.accountsOnDevice();
    if (accounts.isEmpty) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Telefonda kayıtlı hesap yok.')),
      );
      return;
    }
    final account = accounts.firstWhere(
      (a) => a.uid == demoUid,
      orElse: () => accounts.first,
    );
    await store.rememberLogin(account);
    session.signIn(uid: account.uid, displayName: account.displayName);
  }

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
              const Align(
                alignment: Alignment.centerLeft,
                child: KoruMark(size: 72),
              ),
              const SizedBox(height: 20),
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
                onPressed: () => _signIn(context),
              ),
              const SizedBox(height: 16),
              Text(
                'Şimdilik demo hesabıyla giriş yapılıyor; gerçek hesaplar '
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
