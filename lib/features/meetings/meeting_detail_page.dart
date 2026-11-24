import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../app/routes.dart';
import '../../app/session_controller.dart';
import '../../core/widgets/widgets.dart';

/// 05 · Buluşma detayı, opened inside the Buluşmalar tab.
class MeetingDetailPage extends StatelessWidget {
  const MeetingDetailPage({super.key, required this.meetingId});

  final String meetingId;

  @override
  Widget build(BuildContext context) {
    final group = context.watch<SessionController>().groupName;
    return Scaffold(
      appBar: KoruAppBar(subtitle: group),
      body: ScreenPlaceholder(
        label: '05 · Buluşma detayı',
        title: 'Buluşma $meetingId',
        description: 'Kitap, tarih, yer, gelenler ve tek ana buton '
            '"Geliyorum" burada olacak (3. adım).',
        actions: [
          KoruPrimaryButton(
            label: 'Geliyorum',
            icon: Icons.check,
            onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Cevabın 3. adımda kaydedilecek.'),
              ),
            ),
          ),
          KoruOutlinedButton(
            label: 'Değerlendirmeni ekle',
            onPressed: () => context.go(Routes.review(meetingId)),
          ),
        ],
      ),
    );
  }
}
