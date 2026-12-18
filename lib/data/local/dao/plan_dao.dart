import 'package:sqflite/sqflite.dart';

import '../../models/book.dart';
import '../../models/plan.dart';
import 'upsert.dart';

/// Club members, suggested books and votes.
class PlanDao {
  const PlanDao(this._db);

  final DatabaseExecutor _db;

  Future<void> saveMember(String groupId, GroupMember member) => upsert(
        _db,
        'group_members',
        member.toMap(groupId),
        where: 'group_id = ? AND uid = ?',
        whereArgs: [groupId, member.uid],
      );

  Future<List<GroupMember>> members(String groupId) async {
    final rows = await _db.query('group_members',
        where: 'group_id = ?', whereArgs: [groupId], orderBy: 'name ASC');
    return rows.map(GroupMember.fromMap).toList();
  }

  /// Most voted first; the older suggestion wins a tie.
  Future<List<PlanItem>> list(String uid, String groupId) async {
    final rows = await _db.rawQuery('''
SELECT b.*,
       p.id           AS plan_id,
       p.suggested_by AS suggested_by,
       g.name         AS suggested_by_name,
       (SELECT COUNT(*) FROM votes v WHERE v.plan_id = p.id) AS vote_count,
       (SELECT COUNT(*) FROM votes v
         WHERE v.plan_id = p.id AND v.member_uid = ?) AS my_vote
FROM plans p
JOIN books b ON b.id = p.book_id
LEFT JOIN group_members g ON g.group_id = p.group_id AND g.uid = p.suggested_by
WHERE p.group_id = ?
ORDER BY vote_count DESC, p.created_at ASC, p.id ASC''', [uid, groupId]);
    return [
      for (final row in rows)
        PlanItem(
          id: row['plan_id'] as String,
          book: Book.fromMap(row),
          suggestedByUid: row['suggested_by'] as String,
          suggestedByName: row['suggested_by_name'] as String?,
          votes: row['vote_count'] as int,
          mine: row['my_vote'] == 1,
        ),
    ];
  }

  /// False if the club already has this book on its plan.
  Future<bool> add({
    required String uid,
    required String groupId,
    required String bookId,
    required DateTime at,
  }) async {
    final existing = await _db.query('plans',
        columns: ['id'],
        where: 'group_id = ? AND book_id = ?',
        whereArgs: [groupId, bookId]);
    if (existing.isNotEmpty) return false;
    await _db.insert('plans', {
      'id': '$groupId-$bookId',
      'group_id': groupId,
      'book_id': bookId,
      'suggested_by': uid,
      'created_at': at.millisecondsSinceEpoch,
    });
    return true;
  }

  /// The votes on it go with it (ON DELETE CASCADE).
  Future<void> remove(String planId) async {
    await _db.delete('plans', where: 'id = ?', whereArgs: [planId]);
  }

  Future<void> removeBook(String groupId, String bookId) async {
    await _db.delete('plans',
        where: 'group_id = ? AND book_id = ?', whereArgs: [groupId, bookId]);
  }

  /// Moves the member's single vote; null takes it back.
  Future<void> vote({
    required String uid,
    required String groupId,
    required String? planId,
    required DateTime at,
  }) async {
    if (planId == null) {
      await _db.delete('votes',
          where: 'group_id = ? AND member_uid = ?', whereArgs: [groupId, uid]);
      return;
    }
    await upsert(
      _db,
      'votes',
      {
        'group_id': groupId,
        'member_uid': uid,
        'plan_id': planId,
        'updated_at': at.millisecondsSinceEpoch,
      },
      where: 'group_id = ? AND member_uid = ?',
      whereArgs: [groupId, uid],
    );
  }
}
