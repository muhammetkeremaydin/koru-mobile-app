import 'book.dart';

/// A member of a club as the others see them.
class GroupMember {
  const GroupMember({
    required this.uid,
    required this.name,
    required this.color,
  });

  final String uid;
  final String name;

  /// Avatar colour, "#RRGGBB".
  final String color;

  Map<String, Object?> toMap(String groupId) => {
        'group_id': groupId,
        'uid': uid,
        'name': name,
        'color': color,
      };

  factory GroupMember.fromMap(Map<String, Object?> map) => GroupMember(
        uid: map['uid'] as String,
        name: map['name'] as String,
        color: map['color'] as String,
      );
}

/// A suggested book on the Plan screen (07) with its votes.
class PlanItem {
  const PlanItem({
    required this.id,
    required this.book,
    required this.suggestedByUid,
    required this.votes,
    required this.mine,
    this.suggestedByName,
  });

  final String id;
  final Book book;
  final String suggestedByUid;

  /// null when the member left the club.
  final String? suggestedByName;
  final int votes;

  /// The member's own (single) vote is on this book.
  final bool mine;
}
