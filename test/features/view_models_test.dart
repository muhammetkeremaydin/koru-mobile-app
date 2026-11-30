import 'package:flutter_test/flutter_test.dart';
import 'package:koru/app/data_sync.dart';
import 'package:koru/app/view_model.dart';
import 'package:koru/data/local/demo_seed.dart';
import 'package:koru/data/local/sqlite_local_store.dart';
import 'package:koru/features/home/home_view_model.dart';
import 'package:koru/features/meetings/meeting_detail_view_model.dart';
import 'package:koru/features/meetings/meetings_view_model.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

// The ViewModels against the real SQLite store and the demo data.
void main() {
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

  test('home: next is Tutunamayanlar, last is the most recent past', () async {
    final vm = HomeViewModel(
      store: store,
      sync: sync,
      uid: 'demo-efe',
      groupId: 'demo-moda',
    );
    await vm.load();
    expect(vm.state, LoadState.ready);
    expect(vm.next?.meeting.id, 'demo-m4');
    expect(vm.next?.coming, isTrue);
    expect(vm.last?.meeting.id, 'demo-m3');
    vm.dispose();
  });

  test('home: answering tells the other screens', () async {
    final vm = HomeViewModel(
      store: store,
      sync: sync,
      uid: 'demo-efe',
      groupId: 'demo-moda',
    );
    await vm.load();
    var told = 0;
    sync.addListener(() => told++);
    await vm.answerNext(coming: false);
    expect(told, 1);
    await vm.load();
    expect(vm.next?.coming, isFalse);
    vm.dispose();
  });

  test('a club with nothing planned has no next meeting', () async {
    final vm = HomeViewModel(
      store: store,
      sync: sync,
      uid: 'demo-efe',
      groupId: 'demo-ytu',
    );
    await vm.load();
    expect(vm.next, isNull);
    expect(vm.last?.meeting.id, 'demo-y1');
    vm.dispose();
  });

  test('meetings: search by author and by place', () async {
    final vm = MeetingsViewModel(
      store: store,
      sync: sync,
      uid: 'demo-efe',
      groupId: 'demo-moda',
    );
    await vm.load();
    expect(vm.upcoming.map((i) => i.meeting.id), ['demo-m4']);
    expect(vm.past.map((i) => i.meeting.id), ['demo-m3', 'demo-m2', 'demo-m1']);

    await vm.search('Kafka');
    expect(vm.isSearching, isTrue);
    expect(vm.past.map((i) => i.meeting.id), ['demo-m2']);

    await vm.search('çay bahçesi');
    expect(vm.past.map((i) => i.meeting.id), ['demo-m3', 'demo-m1']);

    await vm.search('  ');
    expect(vm.isSearching, isFalse);
    expect(vm.past, hasLength(3));
    vm.dispose();
  });

  test('detail: only a planned future meeting can be answered', () async {
    MeetingDetailViewModel detail(String id) => MeetingDetailViewModel(
          store: store,
          sync: sync,
          uid: 'demo-efe',
          meetingId: id,
          clock: () => now,
        );

    final next = detail('demo-m4');
    await next.load();
    expect(next.item?.book.title, 'Tutunamayanlar');
    expect(next.canAnswer, isTrue);
    await next.answer(coming: false);
    await next.load();
    expect(next.item?.coming, isFalse);

    final past = detail('demo-m1');
    await past.load();
    expect(past.canAnswer, isFalse);
    expect(past.canReview, isTrue);

    final missing = detail('olmayan');
    await missing.load();
    expect(missing.state, LoadState.ready);
    expect(missing.item, isNull);

    for (final vm in [next, past, missing]) {
      vm.dispose();
    }
  });

  test('a disposed ViewModel stops listening', () async {
    final vm = HomeViewModel(
      store: store,
      sync: sync,
      uid: 'demo-efe',
      groupId: 'demo-moda',
    );
    vm.dispose();
    // A disposed ChangeNotifier throws if it is notified again; the
    // ViewModel must have removed itself from DataSync.
    expect(sync.changed, returnsNormally);
    await Future<void>.delayed(Duration.zero);
  });
}
