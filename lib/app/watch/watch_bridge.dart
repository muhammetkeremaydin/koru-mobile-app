import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../data/local/local_store.dart';
import '../data_sync.dart';
import '../session_controller.dart';
import 'watch_actions.dart';
import 'watch_snapshot.dart';

/// State of the Apple Watch as the iPhone sees it.
enum WatchState {
  /// Not asked yet, or this phone cannot have a watch.
  unknown,
  noWatch,
  notInstalled,

  /// Installed; the app on the watch is not open right now.
  installed,

  /// The app is open on the watch: changes arrive at once.
  reachable,
}

/// Talks to the companion Apple Watch app (`ios/KoruWatch`) through the
/// `koru/watch` method channel. The Swift side in `AppDelegate` passes
/// everything on with WatchConnectivity.
///
/// Phone to watch: after every data change ([DataSync]) or session change,
/// a fresh [WatchSnapshot] is published ("publish"). Watch to phone: the
/// native side calls "action" with what the member did on the wrist;
/// [WatchActions] applies it and the reply goes back to the watch.
class WatchBridge extends ChangeNotifier with WidgetsBindingObserver {
  WatchBridge({
    required MethodChannel channel,
    required LocalStore store,
    required DataSync sync,
    required SessionController session,
    DateTime Function()? clock,
  })  : _channel = channel,
        _store = store,
        _sync = sync,
        _session = session,
        _clock = clock ?? DateTime.now,
        _actions = WatchActions(store: store, clock: clock);

  static const String channelName = 'koru/watch';

  final MethodChannel _channel;
  final LocalStore _store;
  final DataSync _sync;
  final SessionController _session;
  final DateTime Function() _clock;
  final WatchActions _actions;

  WatchState _state = WatchState.unknown;
  DateTime? _lastSent;
  bool _publishing = false;
  bool _again = false;
  bool _started = false;
  bool _disposed = false;

  WatchState get state => _state;

  /// When the watch last got fresh data; null if never in this run.
  DateTime? get lastSent => _lastSent;

  void start() {
    if (_started) return;
    _started = true;
    _channel.setMethodCallHandler(_handle);
    _sync.addListener(publish);
    _session.addListener(publish);
    WidgetsBinding.instance.addObserver(this);
    unawaited(refreshStatus());
    publish();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // "In 3 days" becomes "tomorrow" while the phone is in the pocket.
    if (state == AppLifecycleState.resumed) publish();
  }

  Future<void> refreshStatus() async {
    try {
      _setState(await _channel.invokeMapMethod<String, Object?>('status'));
    } on MissingPluginException {
      _setState(null);
    } on PlatformException {
      _setState(null);
    }
  }

  /// Sends the current data to the watch. Calls while a send is running
  /// are folded into one more send at the end.
  void publish() {
    if (_disposed) return;
    if (_publishing) {
      _again = true;
      return;
    }
    _publishing = true;
    unawaited(_publishLoop());
  }

  Future<void> _publishLoop() async {
    try {
      do {
        _again = false;
        final snapshot = await _snapshot();
        if (_disposed) return;
        try {
          final result = await _channel.invokeMapMethod<String, Object?>(
            'publish',
            snapshot,
          );
          if (result?['sent'] == true) _lastSent = _clock();
          _setState(result);
        } on MissingPluginException {
          // Android, tests without a handler: there is no watch.
          return;
        } on PlatformException {
          _setState(null);
        }
      } while (_again && !_disposed);
    } finally {
      _publishing = false;
    }
  }

  Future<Map<String, Object>> _snapshot() async {
    final now = _clock();
    final uid = _session.uid;
    final groupId = _session.groupId;
    if (uid == null) return WatchSnapshot.signedOut(now);
    final name = _session.displayName ?? '';
    if (groupId == null) return WatchSnapshot.noGroup(now, name);
    return WatchSnapshot.build(
      store: _store,
      uid: uid,
      name: name,
      groupId: groupId,
      groupName: _session.groupName ?? '',
      now: now,
    );
  }

  Future<Object?> _handle(MethodCall call) async {
    switch (call.method) {
      case 'action':
        final reply = await _apply(call.arguments);
        return reply.toMap();
      case 'statusChanged':
        _setState(call.arguments);
        return null;
      case 'requestSnapshot':
        publish();
        return null;
      default:
        throw MissingPluginException(call.method);
    }
  }

  Future<WatchReply> _apply(Object? arguments) async {
    final uid = _session.uid;
    final groupId = _session.groupId;
    if (arguments is! Map) {
      return const WatchReply.failed('Bu işlem tanınmadı.');
    }
    if (uid == null || groupId == null) {
      return const WatchReply.failed('Önce telefonda bir gruba gir.');
    }
    final reply = await _actions.apply(arguments, uid: uid, groupId: groupId);
    // The phone screens reload and the watch gets the new numbers.
    if (reply.ok) _sync.changed();
    return reply;
  }

  void _setState(Object? status) {
    final next = switch (status) {
      {'paired': false} => WatchState.noWatch,
      {'installed': false} => WatchState.notInstalled,
      {'reachable': true} => WatchState.reachable,
      {'installed': true} => WatchState.installed,
      _ => WatchState.unknown,
    };
    if (next == _state || _disposed) return;
    _state = next;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    if (_started) {
      _channel.setMethodCallHandler(null);
      _sync.removeListener(publish);
      _session.removeListener(publish);
      WidgetsBinding.instance.removeObserver(this);
    }
    super.dispose();
  }
}
