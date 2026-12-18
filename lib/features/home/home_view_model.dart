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
  List<GroupMember> _attendees = const [];
  PlanItem? _leader;
  int _memberCount = 0;
  bool _canManage = false;

  /// Soonest planned meeting, null if nothing is planned.
  MeetingHistoryItem? get next => _next;

  /// Most recent past meeting, null for a brand new club.
  MeetingHistoryItem? get last => _last;

  /// Who said "Geliyorum" to [next].
  List<GroupMember> get attendees => _attendees;

  /// The book ahead in the vote, null before the first vote.
  PlanItem? get leader => _leader;
  int get memberCount => _memberCount;

  /// Owner or admin: may create meetings.
  bool get canManage => _canManage;

  @override
  Future<void> fetch() async {
    final upcoming = await _store.upcomingForMember(uid, groupId);
    final past = await _store.meetingHistory(uid, groupId);
    final next = upcoming.isEmpty ? null : upcoming.first;
    final attendees = next == null
        ? const <GroupMember>[]
        : await _store.attendees(uid, next.meeting.id);
    final plans = await _store.plans(uid, groupId);
    final members = await _store.members(groupId);
    final groups = await _store.groupsOf(uid);
    _next = next;
    _attendees = attendees;
    _leader = plans.isEmpty || plans.first.votes == 0 ? null : plans.first;
    _memberCount = members.length;
    _canManage = groups.any((m) => m.group.id == groupId && m.canManage);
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
