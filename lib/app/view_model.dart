import 'package:flutter/foundation.dart';

import 'data_sync.dart';

enum LoadState { loading, ready, error }

/// Base of every screen ViewModel (MVVM): holds the loading state, reloads
/// when [DataSync] says local data changed, and never notifies after the
/// screen is gone.
abstract class SyncedViewModel extends ChangeNotifier {
  SyncedViewModel({required this.sync}) {
    sync.addListener(_onSync);
  }

  final DataSync sync;

  LoadState _state = LoadState.loading;
  LoadState get state => _state;

  Object? _error;
  Object? get error => _error;

  bool _disposed = false;

  /// Reads the data for the screen; throw to show the error state.
  @protected
  Future<void> fetch();

  Future<void> load() async {
    try {
      await fetch();
      _state = LoadState.ready;
      _error = null;
    } catch (e) {
      _state = LoadState.error;
      _error = e;
    }
    notifyIfAlive();
  }

  @protected
  void notifyIfAlive() {
    if (!_disposed) notifyListeners();
  }

  void _onSync() => load();

  @override
  void dispose() {
    _disposed = true;
    sync.removeListener(_onSync);
    super.dispose();
  }
}
