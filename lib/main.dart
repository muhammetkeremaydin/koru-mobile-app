import 'package:flutter/foundation.dart' show LicenseEntryWithLineBreaks, LicenseRegistry;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;

import 'core/theme/koru_theme.dart';
import 'core/theme/theme_controller.dart';
import 'features/style_guide/style_guide_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  _registerFontLicenses();
  final themeController = await ThemeController.load();
  runApp(KoruApp(themeController: themeController));
}

/// The bundled fonts are OFL licensed; their licenses appear on the
/// "Lisanslar" page next to the packages'.
void _registerFontLicenses() {
  LicenseRegistry.addLicense(() async* {
    for (final (family, file) in const [
      ('Bricolage Grotesque', 'assets/fonts/OFL-BricolageGrotesque.txt'),
      ('Literata', 'assets/fonts/OFL-Literata.txt'),
    ]) {
      yield LicenseEntryWithLineBreaks(
        [family],
        await rootBundle.loadString(file),
      );
    }
  });
}

/// Root widget. Navigation and the real screens come next; for now the app
/// opens on the style guide so the theme can be checked on a device.
class KoruApp extends StatelessWidget {
  const KoruApp({super.key, required this.themeController});

  final ThemeController themeController;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: themeController,
      builder: (context, _) => MaterialApp(
        title: 'Koru',
        debugShowCheckedModeBanner: false,
        theme: buildKoruTheme(Brightness.light),
        darkTheme: buildKoruTheme(Brightness.dark),
        themeMode: themeController.mode,
        home: StyleGuidePage(themeController: themeController),
      ),
    );
  }
}
