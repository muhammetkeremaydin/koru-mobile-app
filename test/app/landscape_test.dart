import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koru/app/routes.dart';
import 'package:koru/app/session_controller.dart';
import 'package:koru/app/watch/watch_bridge.dart';
import 'package:koru/core/theme/theme_controller.dart';
import 'package:koru/core/widgets/widgets.dart';
import 'package:koru/features/meetings/widgets/meeting_widgets.dart';
import 'package:koru/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/fake_book_catalog.dart';
import '../helpers/fake_local_store.dart';

/// Phone sizes in points: an iPhone 14 and the small iPhone SE.
const _phone = Size(390, 844);
const _smallPhone = Size(375, 667);

void _hold(WidgetTester tester, Size upright, {required bool sideways}) {
  tester.view.devicePixelRatio = 3;
  tester.view.physicalSize = (sideways ? upright.flipped : upright) * 3;
}

SessionController _signedIn() => SessionController(
      uid: 'demo-efe',
      displayName: 'Efe',
      groupId: 'demo-moda',
      groupName: 'Moda Okurları',
    );

Future<void> _pumpApp(
  WidgetTester tester, {
  String location = Routes.home,
  SessionController? session,
  MethodChannel? watchChannel,
}) async {
  SharedPreferences.setMockInitialValues({});
  final theme = await ThemeController.load();
  await tester.pumpWidget(KoruApp(
    themeController: theme,
    store: FakeLocalStore(),
    catalog: FakeBookCatalog(),
    session: session ?? _signedIn(),
    watchChannel: watchChannel,
    initialLocation: location,
  ));
  await tester.pumpAndSettle();
}

Finder _rail(String label) => find.descendant(
      of: find.byType(NavigationRail),
      matching: find.text(label),
    );

void main() {
  testWidgets('sideways the four tabs move to a rail on the left',
      (tester) async {
    _hold(tester, _phone, sideways: true);
    await _pumpApp(tester);
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.byType(NavigationRail), findsOneWidget);
    for (final label in ['Ana sayfa', 'Buluşmalar', 'Plan', 'Profil']) {
      expect(_rail(label), findsOneWidget);
    }
    expect(tester.getTopLeft(find.byType(NavigationRail)).dx, 0);

    await tester.tap(_rail('Plan'));
    await tester.pumpAndSettle();
    expect(find.text('YOL HARİTASI'), findsOneWidget);
  });

  testWidgets('turning the phone keeps the open screen and its back stack',
      (tester) async {
    _hold(tester, _phone, sideways: false);
    await _pumpApp(tester, location: Routes.meetings);
    await tester.tap(find.text('Dönüşüm'));
    await tester.pumpAndSettle();
    expect(find.text('Gelemeyeceğini söylemiştin.'), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);

    _hold(tester, _phone, sideways: true);
    await tester.pumpAndSettle();
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.text('Gelemeyeceğini söylemiştin.'), findsOneWidget);

    _hold(tester, _phone, sideways: false);
    await tester.pumpAndSettle();
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('Gelemeyeceğini söylemiştin.'), findsOneWidget);

    // Back still goes to the list the meeting was opened from.
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('ÖNCEKİ BULUŞMALAR'), findsOneWidget);
  });

  // An overflow ("RenderFlex overflowed") fails the test by itself.
  for (final size in [_phone, _smallPhone]) {
    testWidgets(
        'every screen fits sideways on a ${size.height.round()} '
        'point phone', (tester) async {
      _hold(tester, size, sideways: true);
      for (final location in [
        Routes.home,
        Routes.meetings,
        Routes.meeting('demo-m1'),
        Routes.meeting('demo-m2'),
        Routes.meeting('demo-m4'),
        Routes.review('demo-m1'),
        Routes.plan,
        Routes.suggestBook,
        Routes.profile,
        Routes.addBook,
        Routes.newMeeting(),
        Routes.groups,
      ]) {
        await _pumpApp(tester, location: location);
        expect(tester.takeException(), isNull, reason: location);
        // A new app each time: drop the old one first.
        await tester.pumpWidget(const SizedBox());
      }
      await _pumpApp(tester, session: SessionController());
      expect(find.text('E-posta'), findsOneWidget);
    });
  }

  testWidgets(
      'sideways, home shows the club and the next meeting side by '
      'side; upright, one under the other', (tester) async {
    _hold(tester, _phone, sideways: true);
    await _pumpApp(tester);
    final club = tester.getTopLeft(find.text('Yeni buluşma oluştur'));
    final next = tester.getTopLeft(find.text('SIRADAKİ BULUŞMA'));
    expect(next.dx, greaterThan(club.dx + 200));
    expect(next.dy, lessThan(club.dy));

    _hold(tester, _phone, sideways: false);
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(find.text('SIRADAKİ BULUŞMA')).dy,
      greaterThan(tester.getTopLeft(find.text('Yeni buluşma oluştur')).dy),
    );
  });

  testWidgets('sideways, the meeting detail puts the RSVP next to the book',
      (tester) async {
    _hold(tester, _phone, sideways: true);
    await _pumpApp(tester, location: Routes.meeting('demo-m4'));
    final book = tester.getRect(find.text('Tutunamayanlar'));
    final rsvp = tester.getRect(find.byType(RsvpControl));
    expect(rsvp.left, greaterThan(book.right));
    // Everything needed to answer is on the first screen.
    expect(rsvp.bottom, lessThan(390));
  });

  testWidgets('sideways, the profile summary stays while the shelf scrolls',
      (tester) async {
    _hold(tester, _phone, sideways: true);
    await _pumpApp(tester, location: Routes.profile);
    final stats = tester.getTopLeft(find.text('Ort. puan'));
    final tabs = tester.getTopLeft(find.text('Okuduklarım'));
    expect(tabs.dx, greaterThan(stats.dx));
    expect(find.byType(ListView), findsNWidgets(2));

    await tester.drag(find.byType(ListView).last, const Offset(0, -300));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text('Ort. puan')), stats);
  });

  testWidgets('content keeps out of the notch on either side', (tester) async {
    _hold(tester, _phone, sideways: true);
    // The notch on the left: the rail moves out of its way.
    tester.view.padding = const FakeViewPadding(left: 47 * 3);
    addTearDown(tester.view.resetPadding);
    await _pumpApp(tester);
    expect(
      tester.getTopLeft(find.byIcon(Icons.menu_book)).dx,
      greaterThanOrEqualTo(47),
    );

    // The notch on the right: the screen's content stops before it.
    tester.view.padding = const FakeViewPadding(right: 47 * 3);
    await tester.pumpAndSettle();
    expect(
      tester.getRect(find.byType(InkRule).first).right,
      lessThanOrEqualTo(844 - 47),
    );
  });

  testWidgets('sideways, a long account menu still fits and scrolls',
      (tester) async {
    const channel = MethodChannel(WatchBridge.channelName);
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
        channel, (call) async => {'paired': false});
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    _hold(tester, _smallPhone, sideways: true);
    await _pumpApp(tester, location: Routes.profile, watchChannel: channel);
    await tester.tap(find.byTooltip('Hesap'));
    await tester.pumpAndSettle();
    // A normal sheet stops at 9/16 of 375 points: not enough for four rows.
    for (final item in ['Grubu değiştir', 'Apple Watch', 'Stil rehberi']) {
      expect(find.text(item).hitTestable(), findsOneWidget, reason: item);
    }
    await tester.ensureVisible(find.text('Çıkış yap'));
    await tester.pumpAndSettle();
    expect(find.text('Çıkış yap').hitTestable(), findsOneWidget);

    await tester.tap(find.text('Apple Watch'));
    await tester.pumpAndSettle();
    expect(find.text('Eşleşmiş saat yok'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('sideways, the month picker shows the whole year',
      (tester) async {
    _hold(tester, _phone, sideways: true);
    await _pumpApp(tester, location: Routes.addBook);
    final field = find.descendant(
      of: find.byType(MonthPickerField),
      matching: find.byType(InkWell),
    );
    await tester.ensureVisible(field);
    await tester.pumpAndSettle();
    await tester.tap(field);
    await tester.pumpAndSettle();
    for (final month in ['Oca', 'Haz', 'Tem', 'Kas']) {
      expect(find.text(month).hitTestable(), findsOneWidget, reason: month);
    }
    expect(tester.takeException(), isNull);
  });
}
