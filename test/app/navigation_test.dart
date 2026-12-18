import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koru/app/routes.dart';
import 'package:koru/app/session_controller.dart';
import 'package:koru/core/theme/theme_controller.dart';
import 'package:koru/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/fake_local_store.dart';

SessionController _signedIn() => SessionController(
      uid: 'demo-efe',
      displayName: 'Efe',
      groupId: 'demo-moda',
      groupName: 'Moda Okurları',
    );

Future<ThemeController> _pumpApp(
  WidgetTester tester, {
  SessionController? session,
  String location = Routes.home,
}) async {
  SharedPreferences.setMockInitialValues({});
  final theme = await ThemeController.load();
  await tester.pumpWidget(KoruApp(
    themeController: theme,
    store: FakeLocalStore(),
    session: session ?? SessionController(),
    initialLocation: location,
  ));
  await tester.pumpAndSettle();
  return theme;
}

Finder _tab(String label) => find.descendant(
      of: find.byType(NavigationBar),
      matching: find.text(label),
    );

void main() {
  testWidgets('login, then group, then the four tabs', (tester) async {
    await _pumpApp(tester);
    expect(find.text('Giriş yap'), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);

    await tester.tap(find.text('Giriş yap'));
    await tester.pumpAndSettle();
    expect(find.text('Merhaba Efe, grubunu seç'), findsOneWidget);
    expect(find.text('Yönetici'), findsOneWidget);

    await tester.tap(find.text('Moda Okurları'));
    await tester.pumpAndSettle();
    expect(find.text('SIRADAKİ BULUŞMA'), findsOneWidget);
    expect(find.text('Tutunamayanlar'), findsOneWidget);
    for (final label in ['Ana sayfa', 'Buluşmalar', 'Plan', 'Profil']) {
      expect(_tab(label), findsOneWidget);
    }
  });

  testWidgets('a deep link while signed out goes to login', (tester) async {
    await _pumpApp(tester, location: Routes.meeting('demo-m1'));
    expect(find.text('Giriş yap'), findsOneWidget);
  });

  testWidgets('each tab keeps its own back stack', (tester) async {
    await _pumpApp(tester, session: _signedIn(), location: Routes.meetings);
    expect(find.text('ÖNCEKİ BULUŞMALAR'), findsOneWidget);

    await tester.tap(find.text('Dönüşüm'));
    await tester.pumpAndSettle();
    expect(find.text('Gelemeyeceğini söylemiştin.'), findsOneWidget);

    await tester.tap(_tab('Plan'));
    await tester.pumpAndSettle();
    expect(find.text('YOL HARİTASI'), findsOneWidget);

    await tester.tap(_tab('Buluşmalar'));
    await tester.pumpAndSettle();
    expect(find.text('Gelemeyeceğini söylemiştin.'), findsOneWidget);

    // Tapping the open tab again goes back to its first screen.
    await tester.tap(_tab('Buluşmalar'));
    await tester.pumpAndSettle();
    expect(find.text('ÖNCEKİ BULUŞMALAR'), findsOneWidget);
  });

  testWidgets('review opens full screen and goes back to the meeting',
      (tester) async {
    await _pumpApp(
      tester,
      session: _signedIn(),
      location: Routes.meeting('demo-m2'),
    );
    await tester.ensureVisible(find.text('Değerlendirmeni ekle'));
    await tester.tap(find.text('Değerlendirmeni ekle'));
    await tester.pumpAndSettle();
    expect(find.text('Değerlendir'), findsOneWidget);
    expect(find.text('Okuma durumu'), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Dönüşüm'), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);
  });

  testWidgets('home opens a meeting in the Buluşmalar tab', (tester) async {
    await _pumpApp(tester, session: _signedIn());
    await tester.tap(find.text('Tutunamayanlar'));
    await tester.pumpAndSettle();
    expect(find.text('PLANLANDI'), findsOneWidget);
    final bar = tester.widget<NavigationBar>(find.byType(NavigationBar));
    expect(bar.selectedIndex, 1);
  });

  testWidgets('sign out from the profile returns to login', (tester) async {
    final session = _signedIn();
    await _pumpApp(tester, session: session, location: Routes.profile);
    await tester.tap(find.byTooltip('Hesap'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Çıkış yap'));
    await tester.pumpAndSettle();
    expect(session.signedIn, isFalse);
    expect(find.text('Giriş yap'), findsOneWidget);
  });

  testWidgets('theme switch in the app bar', (tester) async {
    final theme = await _pumpApp(tester, session: _signedIn());
    await tester.tap(find.byTooltip('Koyu tema'));
    await tester.pumpAndSettle();
    expect(theme.mode, ThemeMode.dark);
    expect(find.byTooltip('Açık tema'), findsOneWidget);
  });

  testWidgets('unknown link shows the not found page', (tester) async {
    await _pumpApp(tester, session: _signedIn(), location: '/olmayan-sayfa');
    expect(find.text('Sayfa bulunamadı'), findsOneWidget);
    await tester.tap(find.text('Ana sayfaya dön'));
    await tester.pumpAndSettle();
    expect(find.text('SIRADAKİ BULUŞMA'), findsOneWidget);
  });
}
