import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koru/app/data_sync.dart';
import 'package:koru/app/routes.dart';
import 'package:koru/app/session_controller.dart';
import 'package:koru/app/watch/watch_actions.dart';
import 'package:koru/app/watch/watch_bridge.dart';
import 'package:koru/app/watch/watch_snapshot.dart';
import 'package:koru/core/theme/theme_controller.dart';
import 'package:koru/data/local/demo_seed.dart';
import 'package:koru/data/local/sqlite_local_store.dart';
import 'package:koru/data/models/models.dart';
import 'package:koru/main.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../helpers/fake_local_store.dart';

const _channel = MethodChannel(WatchBridge.channelName);

/// Every value must be something WatchConnectivity can carry.
void _expectPlist(Object? value) {
  switch (value) {
    case String() || int() || double() || bool():
      return;
    case List():
      value.forEach(_expectPlist);
    case Map():
      for (final e in value.entries) {
        expect(e.key, isA<String>());
        _expectPlist(e.value);
      }
    default:
      fail('Not a property-list value: $value');
  }
}

void main() {
  group('on SQLite', () {
    final now = DateTime(2026, 11, 10, 12);
    late SqliteLocalStore store;
    late WatchActions actions;

    setUpAll(sqfliteFfiInit);

    setUp(() async {
      store = await SqliteLocalStore.open(
        factory: databaseFactoryFfi,
        path: inMemoryDatabasePath,
        clock: () => now,
      );
      await seedDemoData(store, now: now);
      actions = WatchActions(store: store, clock: () => now);
    });

    tearDown(() => store.close());

    Future<Map<String, Object>> snapshot({DateTime? at}) =>
        WatchSnapshot.build(
          store: store,
          uid: 'demo-efe',
          name: 'Efe',
          groupId: 'demo-moda',
          groupName: 'Moda Okurları',
          now: at ?? now,
        );

    Future<WatchReply> act(Map<String, Object> action) =>
        actions.apply(action, uid: 'demo-efe', groupId: 'demo-moda');

    test('the snapshot has what the watch shows', () async {
      final s = await snapshot();
      _expectPlist(s);
      expect(s['state'], 'ready');
      expect(s['group'], {'id': 'demo-moda', 'name': 'Moda Okurları', 'members': 5});
      final next = s['next']! as Map;
      expect(next['title'], 'Tutunamayanlar');
      expect(next['coming'], 'yes');
      expect(next['page'], 120);
      expect(next['pages'], 724);
      expect(next['attendees'], 4);
      expect(next['names'], ['Elif', 'Kerem', 'Zeynep']);
      expect(next['color'], matches(RegExp(r'^#[0-9a-f]{6}$')));
      final plans = s['plans']! as List;
      expect(plans, hasLength(4));
      expect((plans.first as Map)['votes'], 2);
      expect(plans.any((p) => (p as Map)['mine'] == true), isFalse);
    });

    test('a meeting to rate shows up until it is rated', () async {
      final m3 = (await store.meetingHistory('demo-efe', 'demo-moda'))
          .firstWhere((i) => i.coming == true);
      final soon = m3.meeting.date.add(const Duration(days: 2));
      expect((await snapshot(at: soon))['toRate'], isNull, reason: 'rated');
      await store.debugDatabase.delete('meeting_reviews',
          where: 'meeting_id = ?', whereArgs: [m3.meeting.id]);
      final toRate = (await snapshot(at: soon))['toRate']! as Map;
      expect(toRate['id'], m3.meeting.id);
      // Two weeks later the watch stops asking.
      final late = m3.meeting.date.add(const Duration(days: 15));
      expect((await snapshot(at: late))['toRate'], isNull);

      final reply = await act({
        'type': 'rateMeeting',
        'meetingId': m3.meeting.id,
        'rating': 9,
      });
      expect(reply.ok, isTrue, reason: reply.message);
      expect((await snapshot(at: soon))['toRate'], isNull);
    });

    test('RSVP, reading progress and vote from the wrist', () async {
      var reply = await act({
        'type': 'rsvp',
        'meetingId': 'demo-m4',
        'coming': false,
      });
      expect(reply.toMap(), {'ok': true, 'message': 'Gelemiyorsun.'});
      final next = (await snapshot())['next']! as Map;
      expect(next['coming'], 'no');
      expect(next['attendees'], 3);

      reply = await act({
        'type': 'progress',
        'meetingId': 'demo-m4',
        'page': 300,
      });
      expect(reply.message, 'Sayfa 300 kaydedildi.');
      expect(((await snapshot())['next']! as Map)['page'], 300);

      // The last page without a rating keeps the book open.
      reply = await act({
        'type': 'progress',
        'meetingId': 'demo-m4',
        'page': 724,
      });
      expect(reply.message, 'Bitti! Puanını telefondan ver.');
      final shelf = await store.bookReviewFor('demo-efe', 'demo-tutunamayanlar');
      expect(shelf?.input.status, ReadingStatus.reading);
      expect(shelf?.input.currentPage, 724);

      final plan = ((await snapshot())['plans']! as List).last as Map;
      reply = await act({'type': 'vote', 'planId': plan['id']! as String});
      expect(reply.ok, isTrue);
      final plans = (await snapshot())['plans']! as List;
      expect(plans.where((p) => (p as Map)['mine'] == true), hasLength(1));

      reply = await act({'type': 'vote', 'planId': ''});
      expect(reply.message, 'Oyun geri alındı.');
    });

    test('the phone rules still apply', () async {
      Future<String> refused(Map<String, Object> action) async {
        final reply = await act(action);
        expect(reply.ok, isFalse);
        return reply.message;
      }

      expect(
        await refused({'type': 'rsvp', 'meetingId': 'demo-m1', 'coming': true}),
        'Bu buluşmaya artık cevap verilemez.',
      );
      expect(
        await refused({'type': 'progress', 'meetingId': 'demo-m4', 'page': 900}),
        contains('724 sayfa'),
      );
      expect(
        await refused({'type': 'rateMeeting', 'meetingId': 'demo-m4', 'rating': 8}),
        'Buluşma henüz olmadı.',
      );
      expect(
        await refused({'type': 'rateMeeting', 'meetingId': 'demo-m1', 'rating': 11}),
        isNotEmpty,
      );
      expect(
        await refused({'type': 'vote', 'planId': 'yok'}),
        'Bu öneri artık planda yok.',
      );
      expect(
        await refused({'type': 'rsvp', 'meetingId': 'yok', 'coming': true}),
        'Buluşma bu grupta yok.',
      );
      expect(await refused({'type': 'sil'}), 'Bu işlem tanınmadı.');
    });

    test('signed out and no club', () {
      expect(WatchSnapshot.signedOut(now)['state'], 'signedOut');
      expect(WatchSnapshot.noGroup(now, 'Efe'), containsPair('me', 'Efe'));
    });
  });

  group('the channel', () {
    final published = <Map<Object?, Object?>>[];
    final status = <String, Object>{
      'paired': true,
      'installed': true,
      'reachable': true,
    };
    late FakeLocalStore store;
    late DataSync sync;
    late SessionController session;
    late WatchBridge bridge;

    TestWidgetsFlutterBinding.ensureInitialized();
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

    setUp(() {
      published.clear();
      messenger.setMockMethodCallHandler(_channel, (call) async {
        if (call.method == 'publish') {
          published.add(call.arguments as Map<Object?, Object?>);
          return {...status, 'sent': true};
        }
        return status;
      });
      store = FakeLocalStore();
      sync = DataSync();
      session = SessionController(
        uid: 'demo-efe',
        displayName: 'Efe',
        groupId: 'demo-moda',
        groupName: 'Moda Okurları',
      );
      bridge = WatchBridge(
        channel: _channel,
        store: store,
        sync: sync,
        session: session,
      )..start();
    });

    tearDown(() {
      bridge.dispose();
      messenger.setMockMethodCallHandler(_channel, null);
    });

    /// What the native side does when the watch sends something.
    Future<Object?> fromWatch(String method, Object? arguments) async {
      const codec = StandardMethodCodec();
      Object? result;
      await messenger.handlePlatformMessage(
        _channel.name,
        codec.encodeMethodCall(MethodCall(method, arguments)),
        (data) => result = data == null ? null : codec.decodeEnvelope(data),
      );
      return result;
    }

    test('publishes on start and after every change', () async {
      await pumpEventQueue();
      expect(published, hasLength(1));
      expect(published.last['state'], 'ready');
      expect(bridge.state, WatchState.reachable);
      expect(bridge.lastSent, isNotNull);

      // Several changes at once end in one more send.
      sync
        ..changed()
        ..changed()
        ..changed();
      await pumpEventQueue();
      expect(published.length, lessThanOrEqualTo(3));

      session.signOut();
      await pumpEventQueue();
      expect(published.last['state'], 'signedOut');
    });

    test('an action from the watch is saved and answered', () async {
      await pumpEventQueue();
      final before = published.length;
      final reply = await fromWatch('action', {
        'type': 'rsvp',
        'meetingId': 'demo-m4',
        'coming': true,
      });
      expect(reply, {'ok': true, 'message': 'Geliyorsun.'});
      expect(store.rsvps['demo-efe|demo-m4'], isTrue);
      await pumpEventQueue();
      expect(published.length, greaterThan(before));
      final next = published.last['next']! as Map;
      expect(next['coming'], 'yes');
    });

    test('without a club the watch is told what to do', () async {
      session.signOut();
      final reply = await fromWatch('action', {
        'type': 'vote',
        'planId': 'x',
      });
      expect(reply, {'ok': false, 'message': 'Önce telefonda bir gruba gir.'});
    });

    test('the watch state follows the native side', () async {
      await fromWatch('statusChanged', {'paired': true, 'installed': false});
      expect(bridge.state, WatchState.notInstalled);
      await fromWatch('statusChanged', {'paired': false});
      expect(bridge.state, WatchState.noWatch);
    });
  });

  testWidgets('the account menu shows the watch state', (tester) async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, (call) async => {
              'paired': true,
              'installed': false,
              'reachable': false,
            });
    addTearDown(() => TestDefaultBinaryMessengerBinding
        .instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, null));
    SharedPreferences.setMockInitialValues({});
    final theme = await ThemeController.load();
    await tester.pumpWidget(KoruApp(
      themeController: theme,
      store: FakeLocalStore(),
      watchChannel: _channel,
      session: SessionController(
        uid: 'demo-efe',
        displayName: 'Efe',
        groupId: 'demo-moda',
        groupName: 'Moda Okurları',
      ),
      initialLocation: Routes.profile,
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Hesap'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Apple Watch'));
    await tester.pumpAndSettle();
    expect(find.text('Koru saatte yüklü değil'), findsOneWidget);
    expect(find.text('Tekrar kontrol et'), findsOneWidget);
  });

  testWidgets('no watch menu without the channel (Android)', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final theme = await ThemeController.load();
    await tester.pumpWidget(KoruApp(
      themeController: theme,
      store: FakeLocalStore(),
      session: SessionController(
        uid: 'demo-efe',
        displayName: 'Efe',
        groupId: 'demo-moda',
        groupName: 'Moda Okurları',
      ),
      initialLocation: Routes.profile,
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Hesap'));
    await tester.pumpAndSettle();
    expect(find.text('Apple Watch'), findsNothing);
  });
}
