import '../../app/view_model.dart';
import '../../data/local/local_store.dart';
import '../../data/models/models.dart';

/// Ana sayfa: the next meeting of the club and the last one.
class HomeViewModel extends SyncedViewModel {
  HomeViewModel({
    required LocalStore store,
    required super.sync,
    required this.uid,
    required this.groupId,
  }) : _store = store;

  final LocalStore _store;
  final String uid;
  final String groupId;

  MeetingHistoryItem? _next;
  MeetingHistoryItem? _last;

  /// Soonest planned meeting, null if nothing is planned.
  MeetingHistoryItem? get next => _next;

  /// Most recent past meeting, null for a brand new club.
  MeetingHistoryItem? get last => _last;

  @override
  Future<void> fetch() async {
    final upcoming = await _store.upcomingForMember(uid, groupId);
    final past = await _store.meetingHistory(uid, groupId);
    _next = upcoming.isEmpty ? null : upcoming.first;
    _last = past.isEmpty ? null : past.first;
  }

  /// "Geliyorum" / "Gelemiyorum" for the next meeting.
  Future<void> answerNext({required bool coming}) async {
    final next = _next;
    if (next == null) return;
    await _store.setRsvp(uid, next.meeting.id, coming: coming);
    sync.changed();
  }
}
