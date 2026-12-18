import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koru/app/routes.dart';
import 'package:koru/app/session_controller.dart';
import 'package:koru/core/theme/theme_controller.dart';
import 'package:koru/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/fake_local_store.dart';

Future<FakeLocalStore> _pump(WidgetTester tester, String location) async {
  SharedPreferences.setMockInitialValues({});
  final theme = await ThemeController.load();
  final store = FakeLocalStore();
  await tester.pumpWidget(KoruApp(
    themeController: theme,
    store: store,
    session: SessionController(
      uid: 'demo-efe',
      displayName: 'Efe',
      groupId: 'demo-moda',
      groupName: 'Moda Okurları',
    ),
    initialLocation: location,
  ));
  await tester.pumpAndSettle();
  return store;
}

/// The page is longer than the test screen and its list is lazy.
Future<void> _scrollTo(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    120,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
}

Finder _tab(String label) => find.descendant(
      of: find.byType(NavigationBar),
      matching: find.text(label),
    );

void main() {
  testWidgets('home shows the next and the last meeting', (tester) async {
    await _pump(tester, Routes.home);
    expect(find.text('Tutunamayanlar'), findsOneWidget);
    expect(find.text('1-4. bölüm'), findsOneWidget);
    expect(find.text('7 gün sonra'), findsOneWidget);
    await _scrollTo(tester, find.text('Dönüşüm'));
    expect(find.text('SON BULUŞMA'), findsOneWidget);
    expect(find.text('Dönüşüm'), findsOneWidget);
  });

  testWidgets('Geliyorum is saved and shown on the detail too',
      (tester) async {
    final store = await _pump(tester, Routes.home);
    await _scrollTo(tester, find.text('Geliyorum'));
    await tester.tap(find.text('Geliyorum'));
    await tester.pumpAndSettle();
    expect(store.rsvps['demo-efe|demo-m4'], isTrue);
    expect(find.text('Geliyorsun'), findsOneWidget);

    await tester.tap(_tab('Buluşmalar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tutunamayanlar'));
    await tester.pumpAndSettle();
    await _scrollTo(tester, find.text('Geliyorsun'));
    expect(find.text('Geliyorsun'), findsOneWidget);

    // Changing the answer on the detail updates the home tab as well.
    await tester.tap(find.text('Gelemiyorum'));
    await tester.pumpAndSettle();
    expect(store.rsvps['demo-efe|demo-m4'], isFalse);
    await tester.tap(_tab('Ana sayfa'));
    await tester.pumpAndSettle();
    expect(find.text('Gelemeyeceğini söyledin.'), findsOneWidget);
  });

  testWidgets('meetings list splits upcoming and past, and searches',
      (tester) async {
    await _pump(tester, Routes.meetings);
    expect(find.text('YAKLAŞAN'), findsOneWidget);
    expect(find.text('Kürk Mantolu Madonna'), findsOneWidget);
    expect(find.text('Buluşma ★ 9\nKitap ★ 8'), findsOneWidget);
    // The other club's meeting is not listed.
    expect(find.text('İnce Memed'), findsNothing);

    await tester.enterText(find.byType(TextField), 'kafka');
    await tester.pumpAndSettle();
    expect(find.text('Dönüşüm'), findsOneWidget);
    expect(find.text('Kürk Mantolu Madonna'), findsNothing);
    expect(find.text('YAKLAŞAN'), findsNothing);

    await tester.enterText(find.byType(TextField), 'zzz');
    await tester.pumpAndSettle();
    expect(find.text('"zzz" için sonuç yok.'), findsOneWidget);
  });

  testWidgets('a past meeting cannot be answered any more', (tester) async {
    await _pump(tester, Routes.meeting('demo-m1'));
    expect(find.text('YAPILDI'), findsOneWidget);
    expect(find.text('Geliyorum'), findsNothing);
    expect(find.text('Geleceğini söylemiştin.'), findsOneWidget);
    expect(find.text('Değerlendirmeni düzenle'), findsOneWidget);
  });

  testWidgets('an unknown meeting id shows a message', (tester) async {
    await _pump(tester, Routes.meeting('olmayan'));
    expect(find.text('Buluşma bulunamadı'), findsOneWidget);
    await tester.tap(find.text('Buluşmalara dön'));
    await tester.pumpAndSettle();
    expect(find.text('ÖNCEKİ BULUŞMALAR'), findsOneWidget);
  });
}
