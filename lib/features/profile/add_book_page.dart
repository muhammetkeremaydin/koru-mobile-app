import 'package:flutter/material.dart';

import '../../core/widgets/widgets.dart';

/// 10 · Okuduğum kitabı ekle, full screen over the tabs.
class AddBookPage extends StatelessWidget {
  const AddBookPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      appBar: KoruAppBar(title: 'Okuduğum kitabı ekle', showThemeToggle: false),
      body: ScreenPlaceholder(
        label: '10 · Kitap ekle',
        title: 'Kulüp dışı okuma',
        description: 'Kulüpte okumadığın bir kitabı bulup rafına '
            'ekleyeceksin (4. ve 5. adım).',
      ),
    );
  }
}
