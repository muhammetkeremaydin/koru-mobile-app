import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koru/app/data_sync.dart';
import 'package:koru/app/routes.dart';
import 'package:koru/app/session_controller.dart';
import 'package:koru/core/format/numbers.dart';
import 'package:koru/core/theme/theme_controller.dart';
import 'package:koru/data/local/demo_seed.dart';
import 'package:koru/data/local/sqlite_local_store.dart';
import 'package:koru/data/models/models.dart';
import 'package:koru/features/profile/profile_view_model.dart';
import 'package:koru/features/profile/widgets/profile_widgets.dart';
import 'package:koru/main.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../helpers/fake_local_store.dart';

Future<void> _pump(WidgetTester tester, FakeLocalStore store) async {
  SharedPreferences.setMockInitialValues({});
  final theme = await ThemeController.load();
  await tester.pumpWidget(KoruApp(
    themeController: theme,
    store: store,
    session: SessionController(
      uid: 'demo-efe',
      displayName: 'Efe Gürel',
      groupId: 'demo-moda',
      groupName: 'Moda Okurları',
    ),
    initialLocation: Routes.profile,
  ));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(sqfliteFfiInit);

  test('labels', () {
    expect(formatRating(8.14), '8,1');
    expect(formatRating(null), '–');
    expect(initialsOf('Ahmet Efe Gürel'), 'AG');
    expect(initialsOf('ismail'), 'İ');
    expect(initialsOf('  '), '?');
  });

  test('the demo shelf, meetings and numbers', () async {
    final now = DateTime(2026, 11, 10, 12);
    final store = await SqliteLocalStore.open(
      factory: databaseFactoryFfi,
      path: inMemoryDatabasePath,
      clock: () => now,
    );
    await seedDemoData(store, now: now);
    final sync = DataSync();
    final vm = ProfileViewModel(
      store: store,
      sync: sync,
      uid: 'demo-efe',
      groupId: 'demo-moda',
    );
    await vm.load();
    expect(vm.role, GroupRole.admin);
    expect(vm.shelf, hasLength(5));
    expect(vm.personalCount, 2);
    expect(vm.meetings.map((i) => i.meeting.id), ['demo-m3', 'demo-m1']);
    expect(vm.stats?.attended, 2);
    expect(vm.stats?.booksFinished, 4);
    expect(vm.stats?.averageBookRating, 8);
    expect(vm.stats?.averageMeetingRating, 8);
    vm.dispose();
    sync.dispose();
    await store.close();
  });

  testWidgets('shelf rows, then the meetings tab', (tester) async {
    final store = FakeLocalStore();
    await store.saveBookReview(
      'demo-efe',
      store.books['madonna']!,
      const BookReviewInput(
        bookId: 'madonna',
        status: ReadingStatus.finished,
        rating: 9,
      ),
      source: BookReviewSource.club,
    );
    await store.saveBookReview(
      'demo-efe',
      const Book(id: 'simyaci', title: 'Simyacı', author: 'Paulo Coelho'),
      const BookReviewInput(bookId: 'simyaci', status: ReadingStatus.reading),
    );
    await _pump(tester, store);
    expect(find.text('Efe Gürel'), findsOneWidget);
    expect(find.text('EG'), findsOneWidget);
    expect(find.text('YÖNETİCİ'), findsOneWidget);
    expect(find.text('2 kitap · 1 tanesi kulüp dışı'), findsOneWidget);
    expect(find.text('KULÜP'), findsOneWidget);
    expect(find.text('★ 9'), findsOneWidget);
    expect(find.text('KENDİ'), findsOneWidget);
    expect(find.text('okunuyor'), findsOneWidget);

    await tester.tap(find.text('Buluşmalarım'));
    await tester.pumpAndSettle();
    expect(find.text('Simyacı'), findsNothing);
    await tester.tap(find.text('Kürk Mantolu Madonna'));
    await tester.pumpAndSettle();
    expect(find.text('Geleceğini söylemiştin.'), findsOneWidget);
    final bar = tester.widget<NavigationBar>(find.byType(NavigationBar));
    expect(bar.selectedIndex, 1);
  });

  testWidgets('an empty shelf says what to do', (tester) async {
    await _pump(tester, FakeLocalStore());
    expect(find.textContaining('Rafın boş.'), findsOneWidget);
  });
}
