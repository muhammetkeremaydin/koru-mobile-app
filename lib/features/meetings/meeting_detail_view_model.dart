import '../../app/view_model.dart';
import '../../data/local/local_store.dart';
import '../../data/models/models.dart';

/// Buluşma detayı: one meeting, its book and what the member did.
class MeetingDetailViewModel extends SyncedViewModel {
  MeetingDetailViewModel({
    required LocalStore store,
    required super.sync,
    required this.uid,
    required this.meetingId,
    DateTime Function()? clock,
  })  : _store = store,
        _clock = clock ?? DateTime.now;

  final LocalStore _store;
  final DateTime Function() _clock;
  final String uid;
  final String meetingId;

  MeetingHistoryItem? _item;
  List<GroupMember> _attendees = const [];
  bool _canManage = false;

  /// null after loading = no meeting with this id.
  MeetingHistoryItem? get item => _item;

  /// RSVP is open while the meeting is planned and has not started.
  bool get canAnswer {
    final m = _item?.meeting;
    return m != null &&
        m.status == MeetingStatus.planned &&
        !m.date.isBefore(_clock());
  }

  /// Everyone who said "Geliyorum", the member included.
  List<GroupMember> get attendees => _attendees;

  /// An owner or admin can call off a meeting that has not started...
  bool get canCancel => _canManage && canAnswer;

  /// ...and close one that has, so it counts as attended.
  bool get canMarkDone {
    final m = _item?.meeting;
    return _canManage &&
        m != null &&
        m.status == MeetingStatus.planned &&
        m.date.isBefore(_clock());
  }

  bool get canReview {
    final m = _item?.meeting;
    return m != null && m.status != MeetingStatus.cancelled;
  }

  @override
  Future<void> fetch() async {
    final item = await _store.meetingForMember(uid, meetingId);
    final attendees = await _store.attendees(uid, meetingId);
    final groups = await _store.groupsOf(uid);
    _item = item;
    _attendees = attendees;
    _canManage = groups
        .any((m) => m.group.id == item?.meeting.groupId && m.canManage);
  }

  Future<void> cancel() async {
    if (canCancel) await _setStatus(MeetingStatus.cancelled);
  }

  Future<void> markDone() async {
    if (canMarkDone) await _setStatus(MeetingStatus.done);
  }

  Future<void> _setStatus(MeetingStatus status) async {
    await _store.setMeetingStatus(meetingId, status);
    sync.changed();
  }

  Future<void> answer({required bool coming}) async {
    if (!canAnswer) return;
    await _store.setRsvp(uid, meetingId, coming: coming);
    sync.changed();
  }
}
