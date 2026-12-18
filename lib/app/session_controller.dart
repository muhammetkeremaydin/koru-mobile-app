import 'package:flutter/foundation.dart';

/// Who is signed in and which club is open.
///
/// Holds the state only; `SessionKeeper` restores and saves it. Step 6
/// takes the account from Firebase Auth.
class SessionController extends ChangeNotifier {
  SessionController({
    bool signedIn = false,
    String? uid,
    String? displayName,
    String? groupId,
    String? groupName,
  })  : _signedIn = signedIn || uid != null,
        _uid = uid,
        _displayName = displayName,
        _groupId = groupId,
        _groupName = groupName;

  bool _signedIn;
  String? _uid;
  String? _displayName;
  String? _groupId;
  String? _groupName;

  bool get signedIn => _signedIn;
  String? get uid => _uid;
  String? get displayName => _displayName;
  String? get groupId => _groupId;
  String? get groupName => _groupName;

  void signIn({required String uid, required String displayName}) {
    _signedIn = true;
    _uid = uid;
    _displayName = displayName;
    notifyListeners();
  }

  void chooseGroup(String id, String name) {
    _groupId = id;
    _groupName = name;
    notifyListeners();
  }

  void signOut() {
    _signedIn = false;
    _uid = null;
    _displayName = null;
    _groupId = null;
    _groupName = null;
    notifyListeners();
  }
}
