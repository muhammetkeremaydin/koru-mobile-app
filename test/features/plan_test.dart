import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koru/app/data_sync.dart';
import 'package:koru/app/routes.dart';
import 'package:koru/app/session_controller.dart';
import 'package:koru/core/theme/theme_controller.dart';
import 'package:koru/data/local/demo_seed.dart';
import 'package:koru/data/local/sqlite_local_store.dart';
import 'package:koru/data/models/models.dart';
import 'package:koru/features/plan/plan_view_model.dart';
import 'package:koru/main.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../helpers/fake_book_catalog.dart';
import '../helpers/fake_local_store.dart';

Future<void> _pump(WidgetTester tester, FakeLocalStore store) async {
  SharedPreferences.setMockInitialValues({});
  final theme = await ThemeController.load();
  await tester.pumpWidget(KoruApp(
    themeController: theme,
    store: store,
    catalog: FakeBookCatalog(),
    session: SessionController(
      uid: 'demo-efe',
      displayName: 'Efe',
      groupId: 'demo-moda',
      groupName: 'Moda Okurları',
    ),
    initialLocation: Routes.plan,
  ));
  await tester.pumpAndSettle();
}

Finder _vote(String title) => find.bySemanticsLabel('$title için oy ver');

void main() {
  group('PlanViewModel on SQLite', () {
    final now = DateTime(2026, 12, 17, 12);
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

    PlanViewModel plan(String uid) => PlanViewModel(
          store: store,
          sync: sync,
          uid: uid,
          groupId: 'demo-moda',
        );

    List<(String, int)> ranking(PlanViewModel vm) =>
        [for (final i in vm.items) (i.book.id, i.votes)];

    PlanItem item(PlanViewModel vm, String bookId) =>
        vm.items.firstWhere((i) => i.book.id == bookId);

    test('one vote per member: voting again moves it', () async {
      final vm = plan('demo-efe');
      await vm.load();
      expect(vm.memberCount, 5);
      expect(vm.canManage, isTrue);
      expect(vm.items.any((i) => i.mine), isFalse);

      await vm.toggleVote(item(vm, 'demo-memed'));
      await vm.load();
      expect(ranking(vm).take(2), [('demo-memed', 3), ('demo-puslu', 2)]);

      await vm.toggleVote(item(vm, 'demo-suc'));
      await vm.load();
      expect(item(vm, 'demo-memed').votes, 2);
      expect(item(vm, 'demo-suc').mine, isTrue);

      // The same button takes the vote back.
      await vm.toggleVote(item(vm, 'demo-suc'));
      await vm.load();
      expect(item(vm, 'demo-suc').votes, 0);
      expect(vm.items.any((i) => i.mine), isFalse);
      vm.dispose();
    });

    test('a book is suggested once; removing it drops its votes', () async {
      final vm = plan('demo-efe');
      await vm.load();
      final puslu = item(vm, 'demo-puslu');
      expect(puslu.suggestedByName, 'Kerem');
      expect(
        await store.addPlan('demo-efe', 'demo-moda', puslu.book),
        isFalse,
      );
      await vm.remove(puslu);
      await vm.load();
      expect(vm.items, hasLength(3));
      final votes = await store.debugDatabase.query('votes');
      expect(votes, hasLength(2));
      vm.dispose();
    });

    test('a plain member removes only their own suggestion', () async {
      final vm = plan('demo-kerem');
      await vm.load();
      expect(vm.canManage, isFalse);
      expect(vm.canRemove(item(vm, 'demo-puslu')), isTrue);
      expect(vm.canRemove(item(vm, 'demo-suc')), isFalse);
      vm.dispose();
    });
  });

  testWidgets('voting moves the book to the top', (tester) async {
    final store = FakeLocalStore();
    await store.addPlan('demo-kerem', 'demo-moda', store.books['donusum']!);
    await store.addPlan('demo-elif', 'demo-moda', store.books['memed']!);
    await store.vote('demo-kerem', 'demo-moda', 'donusum');
    await store.vote('demo-elif', 'demo-moda', 'memed');
    await _pump(tester, store);

    double top(String title) => tester.getTopLeft(find.text(title)).dy;
    expect(top('Dönüşüm'), lessThan(top('İnce Memed')));
    expect(find.text('Öneren: Elif'), findsOneWidget);

    await tester.tap(_vote('İnce Memed'));
    await tester.pumpAndSettle();
    expect(store.votes['demo-efe'], 'memed');
    expect(find.text('Oyum'), findsOneWidget);
    expect(find.text('2 oy'), findsOneWidget);
    expect(top('İnce Memed'), lessThan(top('Dönüşüm')));
  });

  testWidgets('an admin removes a suggestion', (tester) async {
    final store = FakeLocalStore();
    await store.addPlan('demo-kerem', 'demo-moda', store.books['donusum']!);
    await _pump(tester, store);
    await tester.tap(find.text('Dönüşüm'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Öneriyi kaldır'));
    await tester.pumpAndSettle();
    expect(store.planRows, isEmpty);
    expect(find.text('Henüz öneri yok. İlk kitabı sen öner.'), findsOneWidget);
  });

  testWidgets('a suggested book shows up in the list', (tester) async {
    final store = FakeLocalStore();
    await _pump(tester, store);
    await tester.tap(find.text('Kitap öner'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'puslu');
    await tester.tap(find.text('Ara'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('result-ol-OL1W')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Plana ekle'));
    await tester.tap(find.text('Plana ekle'));
    await tester.pumpAndSettle();
    expect(find.text('Puslu Kıtalar Atlası'), findsOneWidget);
    expect(find.text('Öneren: Sen'), findsOneWidget);
    expect(find.text('0 oy'), findsOneWidget);
  });
}
