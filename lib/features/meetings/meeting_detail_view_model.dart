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

  /// null after loading = no meeting with this id.
  MeetingHistoryItem? get item => _item;

  /// RSVP is open while the meeting is planned and has not started.
  bool get canAnswer {
    final m = _item?.meeting;
    return m != null &&
        m.status == MeetingStatus.planned &&
        !m.date.isBefore(_clock());
  }

  bool get canReview {
    final m = _item?.meeting;
    return m != null && m.status != MeetingStatus.cancelled;
  }

  @override
  Future<void> fetch() async {
    _item = await _store.meetingForMember(uid, meetingId);
  }

  Future<void> answer({required bool coming}) async {
    if (!canAnswer) return;
    await _store.setRsvp(uid, meetingId, coming: coming);
    sync.changed();
  }
}
