import 'package:flutter_test/flutter_test.dart';
import 'package:koru/app/session_keeper.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/fake_local_store.dart';

void main() {
  late FakeLocalStore store;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    store = FakeLocalStore();
  });

  test('nobody signed in: starts on the login screen', () async {
    final session = await SessionKeeper(store).restore();
    expect(session.signedIn, isFalse);
  });

  test('the account and its club come back after a restart', () async {
    await store.rememberLogin(store.accounts.single);
    final first = await SessionKeeper(store).restore();
    expect(first.uid, 'demo-efe');
    expect(first.groupId, isNull);
    first.chooseGroup('demo-ytu', 'YTÜ Kitap Kulübü');
    await pumpEventQueue();

    final second = await SessionKeeper(store).restore();
    expect(second.uid, 'demo-efe');
    expect(second.groupName, 'YTÜ Kitap Kulübü');
  });

  test('signing out is remembered too', () async {
    await store.rememberLogin(store.accounts.single);
    final session = await SessionKeeper(store).restore();
    session.signOut();
    await pumpEventQueue();
    expect(store.currentUid, isNull);
    expect((await SessionKeeper(store).restore()).signedIn, isFalse);
  });

  test('a club the member left is not opened', () async {
    SharedPreferences.setMockInitialValues({
      SessionKeeper.groupKey('demo-efe'): 'eski-grup',
    });
    await store.rememberLogin(store.accounts.single);
    final session = await SessionKeeper(store).restore();
    expect(session.signedIn, isTrue);
    expect(session.groupId, isNull);
  });
}
