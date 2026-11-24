import 'package:flutter/material.dart';

import '../../core/widgets/widgets.dart';

/// 08 · Kitap öner, full screen. Step 4 adds the Open Library search.
class SuggestBookPage extends StatelessWidget {
  const SuggestBookPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      appBar: KoruAppBar(title: 'Kitap öner', showThemeToggle: false),
      body: ScreenPlaceholder(
        label: '08 · Kitap öner',
        title: 'Open Library ile ara',
        description: 'Kitabı adıyla arayıp plana ekleyeceksin; bulunamazsa '
            'elle girilecek (4. adım).',
      ),
    );
  }
}
