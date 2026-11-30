import '../../app/view_model.dart';
import '../../data/local/local_store.dart';
import '../../data/models/models.dart';

/// Buluşmalar: upcoming meetings and the searchable history.
class MeetingsViewModel extends SyncedViewModel {
  MeetingsViewModel({
    required LocalStore store,
    required super.sync,
    required this.uid,
    required this.groupId,
  }) : _store = store;

  final LocalStore _store;
  final String uid;
  final String groupId;

  String _query = '';
  List<MeetingHistoryItem> _upcoming = const [];
  List<MeetingHistoryItem> _past = const [];

  String get query => _query;
  List<MeetingHistoryItem> get upcoming => _upcoming;
  List<MeetingHistoryItem> get past => _past;

  bool get isSearching => _query.trim().isNotEmpty;

  @override
  Future<void> fetch() async {
    final q = _query;
    final upcoming = await _store.upcomingForMember(uid, groupId);
    final past = await _store.meetingHistory(uid, groupId, query: q);
    // A newer search may have started while this one ran; keep the newest.
    if (q != _query) return;
    _upcoming = upcoming;
    _past = past;
  }

  Future<void> search(String query) {
    _query = query;
    return load();
  }
}
