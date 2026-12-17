import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koru/app/data_sync.dart';
import 'package:koru/app/routes.dart';
import 'package:koru/app/session_controller.dart';
import 'package:koru/core/theme/theme_controller.dart';
import 'package:koru/core/widgets/widgets.dart';
import 'package:koru/data/local/demo_seed.dart';
import 'package:koru/data/local/sqlite_local_store.dart';
import 'package:koru/data/models/models.dart';
import 'package:koru/features/meetings/review_view_model.dart';
import 'package:koru/main.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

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

Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Finder _rating(String n) =>
    find.descendant(of: find.byType(RatingGrid), matching: find.text(n));

void main() {
  group('ReviewViewModel on SQLite', () {
    final now = DateTime(2026, 11, 10, 12);
    late SqliteLocalStore store;
    late DataSync sync;

    setUpAll(sqfliteFfiInit);

    setUp(() async {
      store = await SqliteLocalStore.open(
        factory: databaseFactoryFfi,
        path: inMemoryDatabasePath,
        clock: () => now,
      );
      await seedDemoData(store, now: now);
      sync = DataSync();
    });

    tearDown(() async {
      sync.dispose();
      await store.close();
    });

    ReviewViewModel review(String meetingId) => ReviewViewModel(
          store: store,
          sync: sync,
          uid: 'demo-efe',
          meetingId: meetingId,
          clock: () => now,
        );

    test('a coming meeting: page progress and a draft note', () async {
      final vm = review('demo-m4');
      await vm.load();
      expect(vm.status, ReadingStatus.reading);
      expect(vm.currentPageController.text, '120');
      expect(vm.progress, closeTo(120 / 724, 0.001));
      expect(vm.canRateMeeting, isFalse);
      expect(vm.meetingCommentController.text, 'İlk dört bölüm');

      vm.currentPageController.text = '900';
      expect(await vm.saveBook(), isFalse);
      expect(vm.problems.single, contains('724 sayfa'));

      vm.currentPageController.text = '300';
      expect(await vm.saveBook(), isTrue);
      final shelf = await store.bookReviewFor('demo-efe', 'demo-tutunamayanlar');
      expect(shelf?.input.currentPage, 300);
      expect(shelf?.source, BookReviewSource.club);

      vm.meetingCommentController.text = 'İlk altı bölüm';
      expect(await vm.saveMeeting(), isTrue);
      final draft = await store.meetingReviewFor('demo-efe', 'demo-m4');
      expect(draft?.isDraft, isTrue);
      expect(draft?.input.comment, 'İlk altı bölüm');
      vm.dispose();
    });

    test('saving one tab keeps what is typed on the other', () async {
      final vm = review('demo-m1');
      await vm.load();
      expect(vm.bookRating, 9);
      expect(vm.meetingRating, 9);

      vm.meetingCommentController.text = 'Daha göndermedim';
      vm.setBookRating(10);
      expect(await vm.saveBook(), isTrue);
      await vm.load();
      expect(vm.meetingCommentController.text, 'Daha göndermedim');
      expect(vm.item?.myBookRating, 10);
      vm.dispose();
    });

    test('a past meeting needs a rating', () async {
      final vm = review('demo-m2');
      await vm.load();
      expect(vm.status, ReadingStatus.finished);
      expect(await vm.saveMeeting(), isFalse);
      expect(vm.problems, ['Buluşmaya bir puan ver.']);
      vm.setMeetingRating(6);
      expect(await vm.saveMeeting(), isTrue);
      expect(vm.meetingDone, isTrue);
      expect(vm.bookDone, isFalse);
      vm.dispose();
    });
  });

  testWidgets('rate the book, then the meeting', (tester) async {
    final store = await _pump(tester, Routes.meeting('demo-m2'));
    await _tapVisible(tester, find.text('Değerlendirmeni ekle'));

    await _tapVisible(tester, find.text('Kaydet'));
    expect(find.text('Kitabı bitirdiysen bir puan ver.'), findsOneWidget);

    await _tapVisible(tester, _rating('8'));
    await _tapVisible(tester, find.text('Kaydet'));
    final book = store.shelfReviews['demo-efe|donusum'];
    expect(book?.input.rating, 8);
    expect(book?.source, BookReviewSource.club);

    // The empty tab opens by itself.
    expect(find.text('Buluşma puanı (1–10)'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5)); // snack bar goes away
    await tester.pumpAndSettle();
    await _tapVisible(tester, _rating('7'));
    await _tapVisible(tester, find.text('Kaydet'));
    expect(store.meetingReviews['demo-efe|demo-m2']?.isDraft, isFalse);

    // Back on the meeting, with both ratings.
    expect(find.text('Değerlendirmeni düzenle'), findsOneWidget);
    expect(find.text('Puanların: Buluşma ★ 7 · Kitap ★ 8'), findsOneWidget);
  });

  testWidgets('before the meeting there is a note instead of a rating',
      (tester) async {
    final store = await _pump(tester, Routes.review('demo-m4'));
    await _tapVisible(tester, find.text('Buluşma'));
    expect(find.text('Buluşma henüz olmadı'), findsOneWidget);
    expect(find.byType(RatingGrid), findsNothing);

    await tester.enterText(find.byType(TextField), 'Selim Işık kimdi?');
    await _tapVisible(tester, find.text('Notu kaydet'));
    final note = store.meetingReviews['demo-efe|demo-m4'];
    expect(note?.isDraft, isTrue);
    expect(note?.input.comment, 'Selim Işık kimdi?');
  });

  testWidgets('an earlier review fills the form', (tester) async {
    await _pump(tester, Routes.review('demo-m1'));
    await _tapVisible(tester, find.text('Buluşma'));
    expect(find.text('Raif Efendi bölümü herkesi susturdu.'), findsOneWidget);
  });
}
