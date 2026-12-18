import 'package:shared_preferences/shared_preferences.dart';

import '../data/local/local_store.dart';
import 'session_controller.dart';

/// Remembers who is signed in and which club is open, so the app starts
/// where it was left. The account comes from the `accounts` table, the
/// club from the preferences (one per account).
class SessionKeeper {
  SessionKeeper(this._store);

  final LocalStore _store;

  static String groupKey(String uid) => 'selected_group_$uid';

  /// Builds the session from what is on the phone and keeps saving it.
  Future<SessionController> restore() async {
    final account = await _store.currentAccount();
    final session = account == null
        ? SessionController()
        : await _sessionOf(account.uid, account.displayName);
    session.addListener(() => _save(session));
    return session;
  }

  Future<SessionController> _sessionOf(String uid, String name) async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(groupKey(uid));
    // A club the member has left is not opened again.
    final groups = await _store.groupsOf(uid);
    for (final m in groups) {
      if (m.group.id == saved) {
        return SessionController(
          uid: uid,
          displayName: name,
          groupId: m.group.id,
          groupName: m.group.name,
        );
      }
    }
    return SessionController(uid: uid, displayName: name);
  }

  Future<void> _save(SessionController session) async {
    final uid = session.uid;
    final groupId = session.groupId;
    if (uid == null) {
      await _store.signOutCurrent();
    } else if (groupId != null) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(groupKey(uid), groupId);
    }
  }
}
