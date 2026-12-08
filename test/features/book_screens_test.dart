import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koru/app/routes.dart';
import 'package:koru/app/session_controller.dart';
import 'package:koru/core/theme/theme_controller.dart';
import 'package:koru/core/widgets/widgets.dart';
import 'package:koru/data/models/models.dart';
import 'package:koru/data/remote/book_catalog.dart';
import 'package:koru/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/fake_book_catalog.dart';
import '../helpers/fake_local_store.dart';

Future<FakeLocalStore> _pump(
  WidgetTester tester,
  String location,
  FakeBookCatalog catalog,
) async {
  SharedPreferences.setMockInitialValues({});
  final theme = await ThemeController.load();
  final store = FakeLocalStore();
  await tester.pumpWidget(KoruApp(
    themeController: theme,
    store: store,
    catalog: catalog,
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

Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _search(WidgetTester tester, String query) async {
  await tester.enterText(find.byType(TextField).first, query);
  await tester.tap(find.text('Ara'));
  await tester.pumpAndSettle();
}

const _first = ValueKey('result-ol-OL1W');

void main() {
  group('08 · Kitap öner', () {
    testWidgets('search, choose and add to the plan', (tester) async {
      final catalog = FakeBookCatalog();
      final store = await _pump(tester, Routes.plan, catalog);
      await _tapVisible(tester, find.text('Kitap öner'));
      expect(find.text('OPEN LIBRARY'), findsOneWidget);

      await _search(tester, 'puslu');
      expect(catalog.queries, ['puslu']);
      expect(find.byKey(_first), findsOneWidget);
      expect(find.text('İhsan Oktay Anar · 1995 · 238 s.'), findsOneWidget);

      await tester.tap(find.byKey(_first));
      await tester.pumpAndSettle();
      expect(find.text('Başlık'), findsOneWidget, reason: 'fields to edit');

      await _tapVisible(tester, find.text('Plana ekle'));
      expect(store.books['ol-OL1W']?.pages, 238);
      expect(find.text('«Puslu Kıtalar Atlası» plana önerildi.'),
          findsOneWidget);
      expect(find.text('OPEN LIBRARY'), findsNothing);
    });

    testWidgets('offline: the message, then manual entry', (tester) async {
      final catalog = FakeBookCatalog(
        error: const BookCatalogException(BookCatalogFailure.offline),
      );
      final store = await _pump(tester, Routes.plan, catalog);
      await _tapVisible(tester, find.text('Kitap öner'));

      await _search(tester, 'Saatleri Ayarlama Enstitüsü');
      expect(find.textContaining('ulaşılamadı'), findsOneWidget);
      expect(find.text('Tekrar dene'), findsOneWidget);

      await _tapVisible(tester, find.text('Bulamadın mı? Elle gir →'));
      // query, title, author, pages
      final fields = find.byType(TextField);
      expect(fields, findsNWidgets(4));
      await tester.enterText(fields.at(2), 'Ahmet Hamdi Tanpınar');
      await tester.enterText(fields.at(3), '382');

      await _tapVisible(tester, find.text('Plana ekle'));
      final added = store.books.values
          .where((b) => b.title == 'Saatleri Ayarlama Enstitüsü')
          .single;
      expect(added.id, startsWith('manual-'));
      expect(added.author, 'Ahmet Hamdi Tanpınar');
      expect(added.pages, 382);
    });

    testWidgets('no result and nothing chosen', (tester) async {
      final catalog = FakeBookCatalog(results: const []);
      await _pump(tester, Routes.plan, catalog);
      await _tapVisible(tester, find.text('Kitap öner'));

      await _search(tester, 'yokböylekitap');
      expect(find.textContaining('"yokböylekitap" için sonuç yok'),
          findsOneWidget);

      await _tapVisible(tester, find.text('Plana ekle'));
      expect(find.text('Önce listeden bir kitap seç ya da elle gir.'),
          findsOneWidget);
    });

    testWidgets('✕ closes without suggesting', (tester) async {
      await _pump(tester, Routes.plan, FakeBookCatalog());
      await _tapVisible(tester, find.text('Kitap öner'));
      await tester.tap(find.byType(CloseButton));
      await tester.pumpAndSettle();
      expect(find.text('OPEN LIBRARY'), findsNothing);
      expect(find.byType(SnackBar), findsNothing);
    });
  });

  group('10 · Okuduğum kitabı ekle', () {
    testWidgets('choose, rate and add to the shelf', (tester) async {
      final store = await _pump(tester, Routes.profile, FakeBookCatalog());
      await _tapVisible(tester, find.text('Okuduğum kitabı ekle'));
      expect(find.text('KULÜP DIŞI OKUMA'), findsOneWidget);

      await _search(tester, 'puslu');
      await tester.tap(find.byKey(_first));
      await tester.pumpAndSettle();
      // The list folds into the chosen book.
      expect(find.text('Değiştir'), findsOneWidget);
      expect(find.byKey(const ValueKey('result-ol-OL2W')), findsNothing);

      await _tapVisible(
        tester,
        find.descendant(of: find.byType(RatingGrid), matching: find.text('7')),
      );
      await _tapVisible(tester, find.text('Favorilerime ekle'));
      await _tapVisible(tester, find.text('Okuduklarıma ekle'));

      final saved = store.shelfReviews['demo-efe|ol-OL1W'];
      expect(saved?.source, BookReviewSource.personal);
      expect(saved?.input.status, ReadingStatus.finished);
      expect(saved?.input.rating, 7);
      expect(store.favoriteKeys, contains('demo-efe|ol-OL1W'));
      expect(find.text('«Puslu Kıtalar Atlası» okuduklarına eklendi.'),
          findsOneWidget);
    });

    testWidgets('finished without a rating stays on the form',
        (tester) async {
      final store = await _pump(tester, Routes.profile, FakeBookCatalog());
      await _tapVisible(tester, find.text('Okuduğum kitabı ekle'));
      await _search(tester, 'puslu');
      await tester.tap(find.byKey(_first));
      await tester.pumpAndSettle();

      await _tapVisible(tester, find.text('Okuduklarıma ekle'));
      expect(find.text('Kitabı bitirdiysen bir puan ver.'), findsOneWidget);
      expect(store.shelfReviews, isEmpty);
    });

    testWidgets('Okuyorum asks for the page and hides the finished date',
        (tester) async {
      await _pump(tester, Routes.profile, FakeBookCatalog());
      await _tapVisible(tester, find.text('Okuduğum kitabı ekle'));
      expect(find.text('Bitirdiğin tarih'), findsOneWidget);

      await _tapVisible(tester, find.text('Okuyorum'));
      expect(find.text('Bitirdiğin tarih'), findsNothing);
      expect(find.text('Kaçıncı sayfadasın? (isteğe bağlı)'), findsOneWidget);
    });
  });
}
