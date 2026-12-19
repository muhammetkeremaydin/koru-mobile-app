import '../../data/local/local_store.dart';
import '../../data/models/models.dart';

/// The answer sent back to the watch for one action.
class WatchReply {
  const WatchReply.ok(this.message) : ok = true;
  const WatchReply.failed(this.message) : ok = false;

  final bool ok;

  /// Short Turkish text the watch shows.
  final String message;

  Map<String, Object> toMap() => {'ok': ok, 'message': message};
}

/// Applies what the member did on the watch to the phone's data, with the
/// same rules as the phone screens. The watch may be minutes behind (a
/// queued action), so everything is checked again here.
class WatchActions {
  WatchActions({required LocalStore store, DateTime Function()? clock})
      : _store = store,
        _clock = clock ?? DateTime.now;

  final LocalStore _store;
  final DateTime Function() _clock;

  Future<WatchReply> apply(
    Map<Object?, Object?> action, {
    required String uid,
    required String groupId,
  }) async {
    try {
      return switch (action['type']) {
        'rsvp' => await _rsvp(uid, groupId, action),
        'progress' => await _progress(uid, groupId, action),
        'vote' => await _vote(uid, groupId, action),
        'rateMeeting' => await _rate(uid, groupId, action),
        _ => const WatchReply.failed('Bu işlem tanınmadı.'),
      };
    } on _Refused catch (e) {
      return WatchReply.failed(e.message);
    } catch (_) {
      return const WatchReply.failed('Telefonda kaydedilemedi.');
    }
  }

  Future<MeetingHistoryItem> _meeting(
    String uid,
    String groupId,
    Map<Object?, Object?> action,
  ) async {
    final id = action['meetingId'];
    final item = id is String ? await _store.meetingForMember(uid, id) : null;
    if (item == null || item.meeting.groupId != groupId) {
      throw const _Refused('Buluşma bu grupta yok.');
    }
    return item;
  }

  Future<WatchReply> _rsvp(
    String uid,
    String groupId,
    Map<Object?, Object?> action,
  ) async {
    final coming = action['coming'];
    if (coming is! bool) throw const _Refused('Cevap eksik.');
    final m = (await _meeting(uid, groupId, action)).meeting;
    if (m.status != MeetingStatus.planned || m.date.isBefore(_clock())) {
      throw const _Refused('Bu buluşmaya artık cevap verilemez.');
    }
    await _store.setRsvp(uid, m.id, coming: coming);
    return WatchReply.ok(coming ? 'Geliyorsun.' : 'Gelemiyorsun.');
  }

  /// Reading progress of the next meeting's book, set with the Digital
  /// Crown. Rating and comment on the shelf stay as they were.
  Future<WatchReply> _progress(
    String uid,
    String groupId,
    Map<Object?, Object?> action,
  ) async {
    final page = action['page'];
    if (page is! int) throw const _Refused('Sayfa eksik.');
    final item = await _meeting(uid, groupId, action);
    final book = item.book;
    final pages = book.pages;
    final old = (await _store.bookReviewFor(uid, book.id))?.input;
    final last = pages != null && page >= pages;
    // "Finished" needs a rating; without one the book stays open on the
    // last page and the phone asks for the rating.
    final finished = last && old?.rating != null;
    final input = BookReviewInput(
      bookId: book.id,
      status: finished ? ReadingStatus.finished : ReadingStatus.reading,
      currentPage: page,
      rating: old?.rating,
      comment: old?.comment,
      finishedAt: finished ? (old?.finishedAt ?? _clock()) : null,
    );
    final problems = input.problems(bookPages: pages);
    if (problems.isNotEmpty) throw _Refused(problems.first);
    await _store.saveBookReview(uid, book, input, source: BookReviewSource.club);
    if (last && !finished) {
      return const WatchReply.ok('Bitti! Puanını telefondan ver.');
    }
    return WatchReply.ok('Sayfa $page kaydedildi.');
  }

  Future<WatchReply> _vote(
    String uid,
    String groupId,
    Map<Object?, Object?> action,
  ) async {
    final id = action['planId'];
    // An empty id takes the vote back.
    final planId = id is String && id.isNotEmpty ? id : null;
    if (planId != null) {
      final plans = await _store.plans(uid, groupId);
      if (!plans.any((p) => p.id == planId)) {
        throw const _Refused('Bu öneri artık planda yok.');
      }
    }
    await _store.vote(uid, groupId, planId);
    return WatchReply.ok(planId == null ? 'Oyun geri alındı.' : 'Oyun verildi.');
  }

  Future<WatchReply> _rate(
    String uid,
    String groupId,
    Map<Object?, Object?> action,
  ) async {
    final rating = action['rating'];
    if (rating is! int) throw const _Refused('Puan eksik.');
    final m = (await _meeting(uid, groupId, action)).meeting;
    final happened = m.status == MeetingStatus.done ||
        (m.status == MeetingStatus.planned && m.date.isBefore(_clock()));
    if (!happened) throw const _Refused('Buluşma henüz olmadı.');
    final old = await _store.meetingReviewFor(uid, m.id);
    final input = MeetingReviewInput(
      meetingId: m.id,
      rating: rating,
      // A note written on the phone before the meeting stays.
      comment: old?.input.comment,
    );
    final problems = input.problems(submitting: true);
    if (problems.isNotEmpty) throw _Refused(problems.first);
    await _store.submitMeetingReview(uid, input);
    return WatchReply.ok('Buluşmaya $rating verdin.');
  }
}

class _Refused implements Exception {
  const _Refused(this.message);

  final String message;
}
