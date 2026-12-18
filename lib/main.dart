import 'package:flutter/foundation.dart'
    show LicenseEntryWithLineBreaks, LicenseRegistry, TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show MethodChannel, rootBundle;
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'app/data_sync.dart';
import 'app/router.dart';
import 'app/routes.dart';
import 'app/session_controller.dart';
import 'app/session_keeper.dart';
import 'app/watch/watch_bridge.dart';
import 'core/theme/koru_theme.dart';
import 'core/theme/theme_controller.dart';
import 'data/local/demo_seed.dart';
import 'data/local/local_store.dart';
import 'data/local/sqlite_local_store.dart';
import 'data/remote/book_catalog.dart';
import 'data/remote/open_library_client.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  _registerFontLicenses();
  final themeController = await ThemeController.load();
  final store = await SqliteLocalStore.open();
  // Fills an empty device with the demo club; real data comes in step 6.
  // The first start still opens on the login screen.
  if (await seedDemoData(store)) await store.signOutCurrent();
  final session = await SessionKeeper(store).restore();
  // Only in the CI build (--dart-define=KORU_CI_DEMO=true): open straight
  // into the demo club, so the iPhone-watch check has data to show.
  if (const bool.fromEnvironment('KORU_CI_DEMO') && !session.signedIn) {
    final accounts = await store.accountsOnDevice();
    if (accounts.isNotEmpty) {
      final me = accounts.first;
      final groups = await store.groupsOf(me.uid);
      session.signIn(uid: me.uid, displayName: me.displayName);
      if (groups.isNotEmpty) {
        session.chooseGroup(groups.first.group.id, groups.first.group.name);
      }
    }
  }
  runApp(KoruApp(
    themeController: themeController,
    store: store,
    session: session,
    // The Apple Watch app only pairs with the iPhone.
    watchChannel: !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS
        ? const MethodChannel(WatchBridge.channelName)
        : null,
  ));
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

/// Root widget: provides the theme, the session, the on-device store,
/// [DataSync] and the book catalog (Open Library), and hands navigation to
/// go_router. With a [watchChannel] (iOS) it also keeps the Apple Watch up
/// to date. [session], [catalog] and [initialLocation] exist for tests.
class KoruApp extends StatefulWidget {
  const KoruApp({
    super.key,
    required this.themeController,
    required this.store,
    this.session,
    this.catalog,
    this.watchChannel,
    this.initialLocation = Routes.home,
  });

  final ThemeController themeController;
  final LocalStore store;
  final SessionController? session;
  final BookCatalog? catalog;
  final MethodChannel? watchChannel;
  final String initialLocation;

  @override
  State<KoruApp> createState() => _KoruAppState();
}

class _KoruAppState extends State<KoruApp> {
  late final SessionController _session =
      widget.session ?? SessionController();
  final DataSync _sync = DataSync();
  late final OpenLibraryClient? _openLibrary =
      widget.catalog == null ? OpenLibraryClient() : null;
  late final BookCatalog _catalog = widget.catalog ?? _openLibrary!;
  late final WatchBridge? _watch = switch (widget.watchChannel) {
    final channel? => WatchBridge(
        channel: channel,
        store: widget.store,
        sync: _sync,
        session: _session,
      )..start(),
    null => null,
  };
  late final GoRouter _router =
      buildRouter(_session, initialLocation: widget.initialLocation);

  @override
  void dispose() {
    _router.dispose();
    _watch?.dispose();
    _sync.dispose();
    _openLibrary?.close();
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
        Provider<BookCatalog>.value(value: _catalog),
        ChangeNotifierProvider<WatchBridge?>.value(value: _watch),
      ],
      child: Consumer<ThemeController>(
        builder: (context, theme, _) => MaterialApp.router(
          title: 'Koru',
          debugShowCheckedModeBanner: false,
          theme: buildKoruTheme(Brightness.light),
          darkTheme: buildKoruTheme(Brightness.dark),
          themeMode: theme.mode,
          // Date and time pickers, tooltips and dialogs in Turkish.
          locale: const Locale('tr'),
          supportedLocales: const [Locale('tr')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          routerConfig: _router,
        ),
      ),
    );
  }
}
