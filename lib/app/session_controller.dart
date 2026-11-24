import 'package:flutter/foundation.dart';

/// Who is signed in and which club is open.
///
/// In-memory for now; step 6 backs it with Firebase Auth and remembers the
/// selected group on the device.
class SessionController extends ChangeNotifier {
  SessionController({bool signedIn = false, String? groupId, String? groupName})
      : _signedIn = signedIn,
        _groupId = groupId,
        _groupName = groupName;

  bool _signedIn;
  String? _groupId;
  String? _groupName;

  bool get signedIn => _signedIn;
  String? get groupId => _groupId;
  String? get groupName => _groupName;

  void signIn() {
    if (_signedIn) return;
    _signedIn = true;
    notifyListeners();
  }

  void chooseGroup(String id, String name) {
    _groupId = id;
    _groupName = name;
    notifyListeners();
  }

  void signOut() {
    _signedIn = false;
    _groupId = null;
    _groupName = null;
    notifyListeners();
  }
}
