import 'package:flutter/painting.dart' show Color;

import '../../core/widgets/book_cover.dart';
import '../../data/local/local_store.dart';
import '../../data/models/models.dart';

/// What the Apple Watch shows, built from the phone's local data.
///
/// The watch cannot run Flutter, so it gets this plain map through the
/// platform channel and WatchConnectivity. WatchConnectivity only carries
/// property-list values: no nulls, so missing fields are left out. Dates
/// are milliseconds since the epoch.
class WatchSnapshot {
  WatchSnapshot._();

  /// Bumped when the watch has to read the map differently.
  static const int version = 1;

  /// A finished meeting can be rated from the watch this long after it.
  static const Duration rateWindow = Duration(days: 14);

  /// Suggested books sent to the watch.
  static const int maxPlans = 4;

  static Map<String, Object> signedOut(DateTime now) =>
      _base('signedOut', now);

  static Map<String, Object> noGroup(DateTime now, String name) =>
      _base('noGroup', now)..['me'] = name;

  static Map<String, Object> _base(String state, DateTime now) => {
        'v': version,
        'state': state,
        'at': now.millisecondsSinceEpoch,
      };

  static Future<Map<String, Object>> build({
    required LocalStore store,
    required String uid,
    required String name,
    required String groupId,
    required String groupName,
    required DateTime now,
  }) async {
    final out = _base('ready', now)
      ..['me'] = name
      ..['group'] = {
        'id': groupId,
        'name': groupName,
        'members': (await store.members(groupId)).length,
      };

    final upcoming = await store.upcomingForMember(uid, groupId);
    if (upcoming.isNotEmpty) {
      out['next'] = await _next(store, uid, upcoming.first);
    }

    final plans = await store.plans(uid, groupId);
    out['plans'] = [
      for (final p in plans.take(maxPlans))
        {
          'id': p.id,
          'title': p.book.title,
          'author': p.book.author,
          'votes': p.votes,
          'mine': p.mine,
          'color': _hex(BookCover.clothFor(p.book.title)),
        },
    ];

    final history = await store.meetingHistory(uid, groupId);
    for (final item in history) {
      if (now.difference(item.meeting.date) > rateWindow) break;
      if (item.meeting.status == MeetingStatus.cancelled) continue;
      if (item.coming == true && item.myMeetingRating == null) {
        out['toRate'] = {
          'id': item.meeting.id,
          'title': item.book.title,
          'date': item.meeting.date.millisecondsSinceEpoch,
          'location': item.meeting.location,
        };
        break;
      }
    }
    return out;
  }

  static Future<Map<String, Object>> _next(
    LocalStore store,
    String uid,
    MeetingHistoryItem item,
  ) async {
    final m = item.meeting;
    final book = item.book;
    final people = await store.attendees(uid, m.id);
    final shelf = await store.bookReviewFor(uid, book.id);
    final pages = book.pages;
    final page = shelf?.input.status == ReadingStatus.finished
        ? pages
        : shelf?.input.currentPage;
    final chapters = m.chapterRange;
    return {
      'id': m.id,
      'date': m.date.millisecondsSinceEpoch,
      'location': m.location,
      if (chapters != null && chapters.isNotEmpty) 'chapters': chapters,
      'bookId': book.id,
      'title': book.title,
      'author': book.author,
      if (pages != null) 'pages': pages,
      if (page != null) 'page': page,
      'color': _hex(BookCover.clothFor(book.title)),
      'coming': switch (item.coming) {
        true => 'yes',
        false => 'no',
        null => 'unknown',
      },
      'attendees': people.length,
      'names': [
        for (final p in people)
          if (p.uid != uid) p.name,
      ],
    };
  }

  static String _hex(Color color) =>
      '#${(color.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';
}
