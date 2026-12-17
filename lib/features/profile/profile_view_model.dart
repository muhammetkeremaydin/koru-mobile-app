import '../../app/view_model.dart';
import '../../data/local/local_store.dart';
import '../../data/models/models.dart';

enum ProfileTab { books, meetings }

/// 09 · Profil: the member's shelf, the meetings they went to and the
/// numbers on top. Counts every club on the phone, not only the open one.
class ProfileViewModel extends SyncedViewModel {
  ProfileViewModel({
    required LocalStore store,
    required super.sync,
    required this.uid,
    required this.groupId,
  }) : _store = store;

  final LocalStore _store;
  final String uid;
  final String groupId;

  ProfileTab _tab = ProfileTab.books;
  ProfileStats? _stats;
  List<ShelfItem> _shelf = const [];
  List<MeetingHistoryItem> _meetings = const [];
  GroupRole? _role;

  ProfileTab get tab => _tab;
  ProfileStats? get stats => _stats;

  /// "Okuduklarım", newest first.
  List<ShelfItem> get shelf => _shelf;

  /// "Buluşmalarım", newest first.
  List<MeetingHistoryItem> get meetings => _meetings;

  /// The member's role in the open club.
  GroupRole? get role => _role;

  /// Books on the shelf that were not read with a club.
  int get personalCount => _shelf
      .where((i) => i.review.source == BookReviewSource.personal)
      .length;

  @override
  Future<void> fetch() async {
    final stats = await _store.stats(uid);
    final shelf = await _store.shelf(uid);
    final meetings = await _store.attendedMeetings(uid);
    final groups = await _store.groupsOf(uid);
    _stats = stats;
    _shelf = shelf;
    _meetings = meetings;
    _role = null;
    for (final m in groups) {
      if (m.group.id == groupId) _role = m.role;
    }
  }

  void setTab(ProfileTab value) {
    _tab = value;
    notifyIfAlive();
  }
}
