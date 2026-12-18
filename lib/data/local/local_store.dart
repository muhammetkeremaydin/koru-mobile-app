import '../models/models.dart';

/// Everything the app keeps on the device.
///
/// ViewModels and repositories depend on this interface only. The real
/// implementation is [SqliteLocalStore]; tests can use it with an
/// in-memory database, or a fake.
abstract interface class LocalStore {
  // Accounts on this device
  Future<List<Account>> accountsOnDevice();
  Future<Account?> currentAccount();

  /// Called after a successful sign-in: saves the profile, updates
  /// last_login_at and makes this the only current account.
  Future<void> rememberLogin(Account account);
  Future<void> signOutCurrent();

  /// "Hesabı bu cihazdan kaldır": deletes the account's own rows and any
  /// cached group or book nobody on the device needs any more.
  Future<void> removeAccount(String uid);

  // Groups
  Future<void> saveMembership(String uid, ClubGroup group, GroupRole role);
  Future<List<Membership>> groupsOf(String uid);

  /// Everyone in the club, not only the accounts on this phone.
  Future<void> saveMembers(String groupId, List<GroupMember> members);
  Future<List<GroupMember>> members(String groupId);

  // Plan (07): suggested books and votes

  /// Most voted first, with [uid]'s own vote marked.
  Future<List<PlanItem>> plans(String uid, String groupId);

  /// Suggests [book] to the club. False if it is already on the plan.
  Future<bool> addPlan(String uid, String groupId, Book book);
  Future<void> removePlan(String planId);

  /// Moves [uid]'s single vote to [planId]; null takes it back.
  Future<void> vote(String uid, String groupId, String? planId);

  // Books and favorites
  Future<void> upsertBooks(List<Book> books);
  Future<void> addFavorite(String uid, Book book);
  Future<void> removeFavorite(String uid, String bookId);
  Future<bool> isFavorite(String uid, String bookId);
  Future<List<Book>> favorites(String uid);

  // Meetings and RSVPs (call upsertBooks first: meetings point to books)
  Future<void> upsertMeetings(List<Meeting> meetings);

  /// "Yeni buluşma": saves the meeting and its book, takes the book off
  /// the plan and answers "Geliyorum" for [uid], all or nothing.
  Future<void> createMeeting(String uid, Meeting meeting, Book book);
  Future<void> setMeetingStatus(String meetingId, MeetingStatus status);

  /// Replaces who, apart from the accounts here, is coming.
  Future<void> saveMemberRsvps(String meetingId, List<String> memberUids);

  /// Everyone coming to the meeting, [uid] included if they said so.
  Future<List<GroupMember>> attendees(String uid, String meetingId);
  Future<List<Meeting>> upcomingMeetings(String groupId);
  Future<List<MeetingHistoryItem>> meetingHistory(
    String uid,
    String groupId, {
    String? query,
  });
  /// Planned meetings from now on with their book and [uid]'s answer,
  /// soonest first.
  Future<List<MeetingHistoryItem>> upcomingForMember(String uid, String groupId);

  /// One meeting with its book, [uid]'s answer and ratings; null if unknown.
  Future<MeetingHistoryItem?> meetingForMember(String uid, String meetingId);
  Future<void> setRsvp(String uid, String meetingId, {required bool coming});

  // Reviews: the review screen (06) has a "Kitap" and a "Buluşma" tab.

  /// Saves the "Buluşma" tab as a draft. Returns false (and changes
  /// nothing) if a sent review already exists; editing a sent review goes
  /// through [submitMeetingReview] again.
  Future<bool> saveMeetingDraft(String uid, MeetingReviewInput draft);

  /// Throws [ArgumentError] with the form messages if the input is invalid.
  Future<void> submitMeetingReview(String uid, MeetingReviewInput review);
  Future<MeetingReview?> meetingReviewFor(String uid, String meetingId);
  Future<List<MeetingReview>> pendingDrafts(String uid);

  /// Saves a book on the member's shelf: from the "Kitap" tab of a club
  /// meeting ([BookReviewSource.club]) or from screen 10 for a book read
  /// outside the club ([BookReviewSource.personal]). A book the club read
  /// stays marked as a club book. Throws [ArgumentError] if invalid.
  Future<void> saveBookReview(
    String uid,
    Book book,
    BookReviewInput review, {
    BookReviewSource source = BookReviewSource.personal,
  });
  Future<BookReview?> bookReviewFor(String uid, String bookId);

  // Profile (09): "Okuduklarım", "Buluşmalarım" and the numbers on top
  Future<List<ShelfItem>> shelf(String uid);
  Future<List<MeetingHistoryItem>> attendedMeetings(String uid);
  Future<ProfileStats> stats(String uid);

  // Sync
  Future<DateTime?> lastSynced(String collection);
  Future<void> markSynced(String collection);

  Future<void> close();
}
