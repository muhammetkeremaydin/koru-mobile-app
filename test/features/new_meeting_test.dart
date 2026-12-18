import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koru/app/data_sync.dart';
import 'package:koru/app/routes.dart';
import 'package:koru/app/session_controller.dart';
import 'package:koru/core/theme/theme_controller.dart';
import 'package:koru/data/local/demo_seed.dart';
import 'package:koru/data/local/sqlite_local_store.dart';
import 'package:koru/data/models/models.dart';
import 'package:koru/features/meetings/meeting_detail_view_model.dart';
import 'package:koru/features/meetings/new_meeting_view_model.dart';
import 'package:koru/features/meetings/widgets/meeting_widgets.dart';
import 'package:koru/main.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../helpers/fake_book_catalog.dart';
import '../helpers/fake_local_store.dart';

Future<void> _pump(
  WidgetTester tester,
  FakeLocalStore store, {
  String location = Routes.home,
  String groupId = 'demo-moda',
}) async {
  SharedPreferences.setMockInitialValues({});
  final theme = await ThemeController.load();
  await tester.pumpWidget(KoruApp(
    themeController: theme,
    store: store,
    catalog: FakeBookCatalog(),
    session: SessionController(
      uid: 'demo-efe',
      displayName: 'Efe',
      groupId: groupId,
      groupName: 'Kulüp',
    ),
    initialLocation: location,
  ));
  await tester.pumpAndSettle();
}

Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  if (finder.evaluate().isEmpty) {
    // Not built yet: the list is lazy.
    await tester.scrollUntilVisible(
      finder,
      120,
      scrollable: find.byType(Scrollable).first,
    );
  }
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  group('on SQLite', () {
    var now = DateTime(2026, 12, 17, 12);
    late SqliteLocalStore store;
    late DataSync sync;

    setUpAll(sqfliteFfiInit);

    setUp(() async {
      now = DateTime(2026, 12, 17, 12);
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

    NewMeetingViewModel form(String uid, {String? planId}) =>
        NewMeetingViewModel(
          store: store,
          sync: sync,
          catalog: FakeBookCatalog(),
          uid: uid,
          groupId: 'demo-moda',
          planId: planId,
          clock: () => now,
        );

    MeetingDetailViewModel detail(String uid, String id) =>
        MeetingDetailViewModel(
          store: store,
          sync: sync,
          uid: uid,
          meetingId: id,
          clock: () => now,
        );

    test('a planned book becomes a meeting and leaves the plan', () async {
      final vm = form('demo-efe', planId: 'demo-moda-demo-puslu');
      await vm.load();
      expect(vm.plan?.book.title, 'Puslu Kıtalar Atlası');

      expect(await vm.save(), isNull);
      expect(vm.problems, hasLength(2), reason: 'day and place are missing');

      vm
        ..setDay(DateTime(2026, 12, 17))
        ..setTime(const TimeOfDay(hour: 11, minute: 0));
      vm.locationController.text = 'Moda Sahili';
      expect(await vm.save(), isNull);
      expect(vm.problems, ['Buluşma zamanı geçmişte kalmış.']);

      vm.setTime(const TimeOfDay(hour: 19, minute: 30));
      final id = await vm.save();
      expect(id, isNotNull);

      final item = await store.meetingForMember('demo-efe', id!);
      expect(item?.meeting.date, DateTime(2026, 12, 17, 19, 30));
      expect(item?.meeting.syncedAt, isNull, reason: 'not in the cloud yet');
      expect(item?.coming, isTrue);
      final plans = await store.plans('demo-efe', 'demo-moda');
      expect(plans.map((p) => p.book.id), isNot(contains('demo-puslu')));
      vm.dispose();
    });

    test('a plain member cannot create or cancel', () async {
      final vm = form('demo-kerem', planId: 'demo-moda-demo-puslu');
      await vm.load();
      expect(vm.canManage, isFalse);
      expect(await vm.save(), isNull);
      vm.dispose();

      final page = detail('demo-kerem', 'demo-m4');
      await page.load();
      expect(page.canCancel, isFalse);
      page.dispose();
    });

    test('attendees follow the own answer', () async {
      final vm = detail('demo-efe', 'demo-m4');
      await vm.load();
      expect(vm.attendees.map((a) => a.name), ['Efe', 'Elif', 'Kerem', 'Zeynep']);
      expect(
        attendeeNames(vm.attendees, 'demo-efe'),
        'Elif, Kerem, Zeynep ve sen',
      );
      await vm.answer(coming: false);
      await vm.load();
      expect(vm.attendees, hasLength(3));
      vm.dispose();
    });

    test('an admin cancels before and closes after the meeting', () async {
      final vm = detail('demo-efe', 'demo-m4');
      await vm.load();
      expect(vm.canCancel, isTrue);
      expect(vm.canMarkDone, isFalse);

      now = now.add(const Duration(days: 8));
      expect(vm.canCancel, isFalse);
      expect(vm.canMarkDone, isTrue);
      await vm.markDone();
      await vm.load();
      expect(vm.item?.meeting.status, MeetingStatus.done);
      expect((await store.stats('demo-efe')).attended, 3);
      vm.dispose();
    });
  });

  testWidgets('from home to a new meeting', (tester) async {
    final store = FakeLocalStore();
    await store.addPlan('demo-kerem', 'demo-moda', store.books['memed']!);
    await _pump(tester, store);

    await _tapVisible(tester, find.text('Yeni buluşma oluştur'));
    await _tapVisible(tester, find.text('İnce Memed'));
    await _tapVisible(tester, find.text('Gün seç'));
    expect(find.text('İptal'), findsOneWidget, reason: 'picker in Turkish');
    await tester.tap(find.text('Tamam'));
    await tester.pumpAndSettle();
    await _tapVisible(tester, find.text('Buluşmayı oluştur'));
    expect(find.text('Nerede buluşacağınızı yaz.'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, 'Beşiktaş');
    await _tapVisible(tester, find.text('Buluşmayı oluştur'));
    expect(store.meetings.last.location, 'Beşiktaş');
    expect(store.planRows, isEmpty);
    // The new meeting is open in the Buluşmalar tab.
    expect(find.text('PLANLANDI'), findsOneWidget);
    expect(find.text('Beşiktaş'), findsOneWidget);
    expect(find.text('1 kişi geliyor'), findsOneWidget);
  });

  testWidgets('a book that is not on the plan', (tester) async {
    final store = FakeLocalStore();
    await _pump(tester, store, location: Routes.newMeeting());
    await tester.enterText(find.byType(TextField).first, 'puslu');
    await tester.tap(find.text('Ara'));
    await tester.pumpAndSettle();
    await _tapVisible(tester, find.byKey(const ValueKey('result-ol-OL1W')));
    expect(find.text('Değiştir'), findsOneWidget);
  });

  testWidgets('members do not see the button', (tester) async {
    await _pump(tester, FakeLocalStore(), groupId: 'demo-ytu');
    expect(find.text('Yeni buluşma oluştur'), findsNothing);
  });

  testWidgets('cancelling asks first', (tester) async {
    final store = FakeLocalStore();
    await _pump(tester, store, location: Routes.meeting('demo-m4'));
    await _tapVisible(tester, find.text('Buluşmayı iptal et'));
    await tester.tap(find.text('Vazgeç'));
    await tester.pumpAndSettle();
    expect(store.meetings.any((m) => m.status == MeetingStatus.cancelled),
        isFalse);

    await _tapVisible(tester, find.text('Buluşmayı iptal et'));
    await tester.tap(find.text('İptal et'));
    await tester.pumpAndSettle();
    expect(store.meetings.where((m) => m.status == MeetingStatus.cancelled),
        hasLength(1));
    expect(find.text('Buluşmayı iptal et'), findsNothing);
  });
}
