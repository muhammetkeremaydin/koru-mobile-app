import 'package:flutter/material.dart';

import '../../core/widgets/widgets.dart';

/// 06 · Değerlendir, full screen over the tabs. Step 5 adds the "Kitap"
/// and "Buluşma" tabs with the rating grid.
class ReviewPage extends StatelessWidget {
  const ReviewPage({super.key, required this.meetingId});

  final String meetingId;

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      appBar: KoruAppBar(title: 'Değerlendir', showThemeToggle: false),
      body: ScreenPlaceholder(
        label: '06 · Değerlendir',
        title: 'Kitap ve buluşma',
        description: 'Kitap ve buluşma ayrı sekmelerde 1-10 puanlanacak '
            '(5. adım).',
      ),
    );
  }
}
