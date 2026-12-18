import '../../app/view_model.dart';
import '../../data/local/local_store.dart';
import '../../data/models/models.dart';

/// 07 · Plan: the suggested books and the vote for the next one. Every
/// member has one vote and can move it or take it back.
class PlanViewModel extends SyncedViewModel {
  PlanViewModel({
    required LocalStore store,
    required super.sync,
    required this.uid,
    required this.groupId,
  }) : _store = store;

  final LocalStore _store;
  final String uid;
  final String groupId;

  List<PlanItem> _items = const [];
  int _memberCount = 1;
  bool _canManage = false;

  /// Most voted first.
  List<PlanItem> get items => _items;
  int get memberCount => _memberCount;

  /// Owner or admin of the club.
  bool get canManage => _canManage;

  bool canRemove(PlanItem item) => _canManage || item.suggestedByUid == uid;

  @override
  Future<void> fetch() async {
    final items = await _store.plans(uid, groupId);
    final members = await _store.members(groupId);
    final groups = await _store.groupsOf(uid);
    _items = items;
    _memberCount = members.isEmpty ? 1 : members.length;
    _canManage = groups.any((m) => m.group.id == groupId && m.canManage);
  }

  /// Votes for [item], or takes the vote back if it was already there.
  Future<void> toggleVote(PlanItem item) async {
    await _store.vote(uid, groupId, item.mine ? null : item.id);
    sync.changed();
  }

  Future<void> remove(PlanItem item) async {
    if (!canRemove(item)) return;
    await _store.removePlan(item.id);
    sync.changed();
  }
}
