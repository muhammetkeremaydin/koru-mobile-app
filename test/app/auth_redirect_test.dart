import 'package:flutter_test/flutter_test.dart';
import 'package:koru/app/router.dart';
import 'package:koru/app/routes.dart';
import 'package:koru/app/session_controller.dart';

void main() {
  test('signed out: everything goes to login', () {
    final s = SessionController();
    expect(authRedirect(s, Routes.home), Routes.login);
    expect(authRedirect(s, Routes.meeting('m1')), Routes.login);
    expect(authRedirect(s, Routes.groups), Routes.login);
    expect(authRedirect(s, Routes.login), isNull);
  });

  test('signed in without a group: only the group picker', () {
    final s = SessionController(signedIn: true);
    expect(authRedirect(s, Routes.home), Routes.groups);
    expect(authRedirect(s, Routes.login), Routes.groups);
    expect(authRedirect(s, Routes.groups), isNull);
  });

  test('signed in with a group: free to move, login sends home', () {
    final s = SessionController(
        signedIn: true, groupId: 'demo-moda', groupName: 'Moda Okurları');
    expect(authRedirect(s, Routes.meeting('m1')), isNull);
    expect(authRedirect(s, Routes.groups), isNull);
    expect(authRedirect(s, Routes.login), Routes.home);
  });

  test('sign out clears the group', () {
    final s = SessionController(signedIn: true, groupId: 'g', groupName: 'G');
    var notified = 0;
    s.addListener(() => notified++);
    s.signOut();
    expect(s.signedIn, isFalse);
    expect(s.groupId, isNull);
    expect(notified, 1);
  });
}
