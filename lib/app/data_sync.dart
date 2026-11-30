import 'package:flutter/foundation.dart';

/// Tells every open screen that local data changed (an RSVP, a review), so
/// a tab that stayed in the background shows fresh numbers when it comes
/// back. ViewModels listen to it and reload.
class DataSync extends ChangeNotifier {
  void changed() => notifyListeners();
}
