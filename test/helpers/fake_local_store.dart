import 'package:koru/data/local/local_store.dart';
import 'package:koru/data/models/models.dart';

/// In-memory [LocalStore] for widget tests. Real sqflite calls do not
/// finish inside the fake clock of testWidgets, these do. Only what the
/// screens of steps 3 to 6 use is written; any other call fails the test
/// loudly.
class FakeLocalStore implements LocalStore {
  FakeLocalStore({DateTime? now}) : now = now ?? DateTime.now() {
    DateTime day(int d) => DateTime(this.now.year, this.now.month,
        this.now.day + d, 19);
    accounts.add(Account(
      uid: 'demo-efe',
      email: 'efe@ornek.com',
      displayName: 'Efe',
      lastLoginAt: this.now,
    ));
    memberships['demo-efe'] = const [
      Membership(
        group: ClubGroup(id: 'demo-moda', name: 'Moda Okurları'),
        role: GroupRole.admin,
      ),
      Membership(
        group: ClubGroup(id: 'demo-ytu', name: 'YTÜ Kitap Kulübü'),
        role: GroupRole.member,
      ),
    ];
    for (final b in const [
      Book(id: 'madonna', title: 'Kürk Mantolu Madonna', author: 'Sabahattin Ali'),
      Book(id: 'donusum', title: 'Dönüşüm', author: 'Franz Kafka'),
      Book(id: 'tutunamayanlar', title: 'Tutunamayanlar', author: 'Oğuz Atay'),
      Book(id: 'memed', title: 'İnce Memed', author: 'Yaşar Kemal'),
    ]) {
      books[b.id] = b;
    }
    meetings.addAll([
      Meeting(
        id: 'demo-m1',
        groupId: 'demo-moda',
        bookId: 'madonna',
        date: day(-84),
        location: 'Moda Sahili, çay bahçesi',
        status: MeetingStatus.done,
      ),
      Meeting(
        id: 'demo-m2',
        groupId: 'demo-moda',
        bookId: 'donusum',
        date: day(-56),
        location: 'Kadıköy, kitapçı kafe',
        status: MeetingStatus.done,
      ),
      Meeting(
        id: 'demo-m4',
        groupId: 'demo-moda',
        bookId: 'tutunamayanlar',
        date: day(7),
        location: 'Kadıköy, kitapçı kafe',
        chapterRange: '1-4. bölüm',
      ),
      Meeting(
        id: 'demo-y1',
        groupId: 'demo-ytu',
        bookId: 'memed',
        date: day(-14),
        location: 'Davutpaşa Kampüsü, kütüphane',
        status: MeetingStatus.done,
      ),
    ]);
    rsvps['demo-efe|demo-m1'] = true;
    rsvps['demo-efe|demo-m2'] = false;
    meetingRatings['demo-efe|demo-m1'] = 9;
    meetingReviews['demo-efe|demo-m1'] = MeetingReview(
      accountUid: 'demo-efe',
      input: const MeetingReviewInput(
        meetingId: 'demo-m1',
        rating: 9,
        comment: 'Raif Efendi bölümü herkesi susturdu.',
      ),
      isDraft: false,
      updatedAt: this.now,
    );
    bookRatings['demo-efe|madonna'] = 8;
  }

  final DateTime now;
  final List<Account> accounts = [];
  String? currentUid;
  final Map<String, List<Membership>> memberships = {};
  final Map<String, Book> books = {};
  final List<Meeting> meetings = [];
  final Map<String, bool> rsvps = {};
  final Map<String, int> meetingRatings = {};
  final Map<String, int> bookRatings = {};

  /// Sent and draft meeting reviews, keyed 'uid|meetingId'.
  final Map<String, MeetingReview> meetingReviews = {};

  /// Plan of the open club; a plan's id is its book id here.
  final List<GroupMember> clubMembers = [
    const GroupMember(uid: 'demo-efe', name: 'Efe', color: '#1F5874'),
    const GroupMember(uid: 'demo-kerem', name: 'Kerem', color: '#B5433A'),
    const GroupMember(uid: 'demo-elif', name: 'Elif', color: '#2F7A5C'),
  ];
  final List<({String bookId, String by})> planRows = [];
  final Map<String, String> votes = {};

  /// Other members coming, by meeting id.
  final Map<String, List<String>> memberRsvps = {
    'demo-m4': ['demo-kerem'],
  };

  /// Shelf entries and favorites, keyed 'uid|bookId'.
  final Map<String, BookReview> shelfReviews = {};
  final Set<String> favoriteKeys = {};

  MeetingHistoryItem _item(String uid, Meeting m) => MeetingHistoryItem(
        meeting: m,
        book: books[m.bookId]!,
        coming: rsvps['$uid|${m.id}'],
        myMeetingRating: meetingRatings['$uid|${m.id}'],
        myBookRating: bookRatings['$uid|${m.bookId}'],
      );

  @override
  Future<List<Account>> accountsOnDevice() async => List.of(accounts);

  @override
  Future<void> rememberLogin(Account account) async {
    currentUid = account.uid;
  }

  @override
  Future<Account?> currentAccount() async =>
      accounts.where((a) => a.uid == currentUid).firstOrNull;

  @override
  Future<void> signOutCurrent() async => currentUid = null;

  @override
  Future<List<Membership>> groupsOf(String uid) async =>
      memberships[uid] ?? const [];

  @override
  Future<List<MeetingHistoryItem>> upcomingForMember(
    String uid,
    String groupId,
  ) async {
    final list = meetings
        .where((m) =>
            m.groupId == groupId &&
            m.status == MeetingStatus.planned &&
            !m.date.isBefore(now))
        .toList()
      ..sort((a, b) => a.date.compareTo(b.date));
    return [for (final m in list) _item(uid, m)];
  }

  @override
  Future<List<MeetingHistoryItem>> meetingHistory(
    String uid,
    String groupId, {
    String? query,
  }) async {
    final q = query?.trim().toLowerCase() ?? '';
    final list = meetings.where((m) {
      if (m.groupId != groupId) return false;
      final past = m.status == MeetingStatus.done ||
          (m.status == MeetingStatus.planned && m.date.isBefore(now));
      if (!past) return false;
      if (q.isEmpty) return true;
      final b = books[m.bookId]!;
      return '${b.title} ${b.author} ${m.location}'.toLowerCase().contains(q);
    }).toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    return [for (final m in list) _item(uid, m)];
  }

  @override
  Future<MeetingHistoryItem?> meetingForMember(
    String uid,
    String meetingId,
  ) async {
    for (final m in meetings) {
      if (m.id == meetingId) return _item(uid, m);
    }
    return null;
  }

  @override
  Future<void> setRsvp(
    String uid,
    String meetingId, {
    required bool coming,
  }) async {
    rsvps['$uid|$meetingId'] = coming;
  }

  @override
  Future<MeetingReview?> meetingReviewFor(String uid, String meetingId) async =>
      meetingReviews['$uid|$meetingId'];

  @override
  Future<bool> saveMeetingDraft(String uid, MeetingReviewInput draft) async {
    final existing = meetingReviews['$uid|${draft.meetingId}'];
    if (existing != null && !existing.isDraft) return false;
    meetingReviews['$uid|${draft.meetingId}'] = MeetingReview(
      accountUid: uid,
      input: draft,
      isDraft: true,
      updatedAt: now,
    );
    return true;
  }

  @override
  Future<void> submitMeetingReview(
    String uid,
    MeetingReviewInput review,
  ) async {
    final problems = review.problems(submitting: true);
    if (problems.isNotEmpty) throw ArgumentError(problems.join('\n'));
    final key = '$uid|${review.meetingId}';
    meetingReviews[key] = MeetingReview(
      accountUid: uid,
      input: review,
      isDraft: false,
      updatedAt: now,
    );
    meetingRatings[key] = review.rating!;
  }

  @override
  Future<void> createMeeting(String uid, Meeting meeting, Book book) async {
    books[book.id] = book;
    meetings.add(meeting);
    rsvps['$uid|${meeting.id}'] = true;
    await removePlan(book.id);
  }

  @override
  Future<void> setMeetingStatus(String meetingId, MeetingStatus status) async {
    final i = meetings.indexWhere((m) => m.id == meetingId);
    meetings[i] = meetings[i].copyWith(status: status);
  }

  @override
  Future<List<GroupMember>> attendees(String uid, String meetingId) async => [
        for (final m in clubMembers)
          if (m.uid == uid
              ? rsvps['$uid|$meetingId'] ?? false
              : memberRsvps[meetingId]?.contains(m.uid) ?? false)
            m,
      ];

  @override
  Future<List<GroupMember>> members(String groupId) async => clubMembers;

  @override
  Future<List<PlanItem>> plans(String uid, String groupId) async {
    final list = [
      for (final p in planRows)
        PlanItem(
          id: p.bookId,
          book: books[p.bookId]!,
          suggestedByUid: p.by,
          suggestedByName:
              clubMembers.where((m) => m.uid == p.by).firstOrNull?.name,
          votes: votes.values.where((v) => v == p.bookId).length,
          mine: votes[uid] == p.bookId,
        ),
    ];
    // Stable: equal votes keep the order they were suggested in.
    final order = {for (final (i, p) in list.indexed) p.id: i};
    return list
      ..sort((a, b) => a.votes != b.votes
          ? b.votes.compareTo(a.votes)
          : order[a.id]!.compareTo(order[b.id]!));
  }

  @override
  Future<bool> addPlan(String uid, String groupId, Book book) async {
    books[book.id] = book;
    if (planRows.any((p) => p.bookId == book.id)) return false;
    planRows.add((bookId: book.id, by: uid));
    return true;
  }

  @override
  Future<void> removePlan(String planId) async {
    planRows.removeWhere((p) => p.bookId == planId);
    votes.removeWhere((_, v) => v == planId);
  }

  @override
  Future<void> vote(String uid, String groupId, String? planId) async {
    planId == null ? votes.remove(uid) : votes[uid] = planId;
  }

  @override
  Future<void> upsertBooks(List<Book> list) async {
    for (final b in list) {
      books[b.id] = b;
    }
  }

  @override
  Future<void> saveBookReview(
    String uid,
    Book book,
    BookReviewInput review, {
    BookReviewSource source = BookReviewSource.personal,
  }) async {
    final problems = review.problems(bookPages: book.pages);
    if (problems.isNotEmpty) throw ArgumentError(problems.join('\n'));
    books[book.id] = book;
    shelfReviews['$uid|${book.id}'] = BookReview(
      accountUid: uid,
      input: review,
      source: source,
      updatedAt: now,
    );
    final rating = review.rating;
    if (rating != null) bookRatings['$uid|${book.id}'] = rating;
  }

  @override
  Future<BookReview?> bookReviewFor(String uid, String bookId) async =>
      shelfReviews['$uid|$bookId'];

  @override
  Future<List<ShelfItem>> shelf(String uid) async => [
        for (final r in shelfReviews.values)
          if (r.accountUid == uid)
            ShelfItem(book: books[r.input.bookId]!, review: r),
      ];

  @override
  Future<List<MeetingHistoryItem>> attendedMeetings(String uid) async => [
        for (final m in meetings)
          if (m.status == MeetingStatus.done && rsvps['$uid|${m.id}'] == true)
            _item(uid, m),
      ];

  @override
  Future<ProfileStats> stats(String uid) async => ProfileStats(
        attended: (await attendedMeetings(uid)).length,
        booksFinished: (await shelf(uid))
            .where((i) => i.review.input.status == ReadingStatus.finished)
            .length,
        favorites: favoriteKeys.length,
      );

  @override
  Future<void> addFavorite(String uid, Book book) async {
    books[book.id] = book;
    favoriteKeys.add('$uid|${book.id}');
  }

  @override
  Future<void> removeFavorite(String uid, String bookId) async {
    favoriteKeys.remove('$uid|$bookId');
  }

  @override
  Future<bool> isFavorite(String uid, String bookId) async =>
      favoriteKeys.contains('$uid|$bookId');

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('FakeLocalStore: ${invocation.memberName}');
}
