import 'package:flutter/foundation.dart' show LicenseEntryWithLineBreaks, LicenseRegistry;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'app/data_sync.dart';
import 'app/router.dart';
import 'app/routes.dart';
import 'app/session_controller.dart';
import 'core/theme/koru_theme.dart';
import 'core/theme/theme_controller.dart';
import 'data/local/demo_seed.dart';
import 'data/local/local_store.dart';
import 'data/local/sqlite_local_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  _registerFontLicenses();
  final themeController = await ThemeController.load();
  final store = await SqliteLocalStore.open();
  // Fills an empty device with the demo club; real data comes in step 6.
  await seedDemoData(store);
  runApp(KoruApp(themeController: themeController, store: store));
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

/// Root widget: provides the theme, the session, the on-device store and
/// [DataSync], and hands navigation to go_router. [session] and
/// [initialLocation] exist for tests.
class KoruApp extends StatefulWidget {
  const KoruApp({
    super.key,
    required this.themeController,
    required this.store,
    this.session,
    this.initialLocation = Routes.home,
  });

  final ThemeController themeController;
  final LocalStore store;
  final SessionController? session;
  final String initialLocation;

  @override
  State<KoruApp> createState() => _KoruAppState();
}

class _KoruAppState extends State<KoruApp> {
  late final SessionController _session =
      widget.session ?? SessionController();
  final DataSync _sync = DataSync();
  late final GoRouter _router =
      buildRouter(_session, initialLocation: widget.initialLocation);

  @override
  void dispose() {
    _router.dispose();
    _sync.dispose();
    if (widget.session == null) _session.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<ThemeController>.value(
          value: widget.themeController,
        ),
        ChangeNotifierProvider<SessionController>.value(value: _session),
        Provider<LocalStore>.value(value: widget.store),
        ChangeNotifierProvider<DataSync>.value(value: _sync),
      ],
      child: Consumer<ThemeController>(
        builder: (context, theme, _) => MaterialApp.router(
          title: 'Koru',
          debugShowCheckedModeBanner: false,
          theme: buildKoruTheme(Brightness.light),
          darkTheme: buildKoruTheme(Brightness.dark),
          themeMode: theme.mode,
          routerConfig: _router,
        ),
      ),
    );
  }
}
