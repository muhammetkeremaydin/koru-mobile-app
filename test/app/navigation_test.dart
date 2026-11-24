import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koru/app/routes.dart';
import 'package:koru/app/session_controller.dart';
import 'package:koru/core/theme/theme_controller.dart';
import 'package:koru/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

SessionController _signedIn() => SessionController(
      signedIn: true,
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
    expect(find.text('Grubunu seç'), findsOneWidget);

    await tester.tap(find.text('Moda Okurları'));
    await tester.pumpAndSettle();
    expect(find.text('03 · ANA SAYFA'), findsOneWidget);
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
    expect(find.text('04 · BULUŞMALAR'), findsOneWidget);

    await tester.tap(find.text('Buluşmayı aç'));
    await tester.pumpAndSettle();
    expect(find.text('05 · BULUŞMA DETAYI'), findsOneWidget);

    await tester.tap(_tab('Plan'));
    await tester.pumpAndSettle();
    expect(find.text('07 · PLAN'), findsOneWidget);

    await tester.tap(_tab('Buluşmalar'));
    await tester.pumpAndSettle();
    expect(find.text('05 · BULUŞMA DETAYI'), findsOneWidget);

    // Tapping the open tab again goes back to its first screen.
    await tester.tap(_tab('Buluşmalar'));
    await tester.pumpAndSettle();
    expect(find.text('04 · BULUŞMALAR'), findsOneWidget);
  });

  testWidgets('review opens full screen and goes back to the meeting',
      (tester) async {
    await _pumpApp(
      tester,
      session: _signedIn(),
      location: Routes.meeting('demo-m1'),
    );
    await tester.tap(find.text('Değerlendirmeni ekle'));
    await tester.pumpAndSettle();
    expect(find.text('06 · DEĞERLENDİR'), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('05 · BULUŞMA DETAYI'), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);
  });

  testWidgets('home opens a meeting in the Buluşmalar tab', (tester) async {
    await _pumpApp(tester, session: _signedIn());
    await tester.tap(find.text('Buluşmayı aç'));
    await tester.pumpAndSettle();
    expect(find.text('Buluşma demo-m4'), findsOneWidget);
    final bar = tester.widget<NavigationBar>(find.byType(NavigationBar));
    expect(bar.selectedIndex, 1);
  });

  testWidgets('sign out from the profile returns to login', (tester) async {
    final session = _signedIn();
    await _pumpApp(tester, session: session, location: Routes.profile);
    await tester.ensureVisible(find.text('Çıkış yap'));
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
    expect(find.text('03 · ANA SAYFA'), findsOneWidget);
  });
}
