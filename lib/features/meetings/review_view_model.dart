import 'package:flutter/widgets.dart';

import '../../app/view_model.dart';
import '../../data/local/local_store.dart';
import '../../data/models/models.dart';

enum ReviewTab { book, meeting }

/// 06 · Değerlendir: the book and the evening are rated separately.
///
/// The "Kitap" tab goes on the member's shelf ([BookReviewSource.club]),
/// the "Buluşma" tab is a review of the meeting. Before the meeting takes
/// place the second tab only keeps a note, saved as a draft.
class ReviewViewModel extends SyncedViewModel {
  ReviewViewModel({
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

  final currentPageController = TextEditingController();
  final bookCommentController = TextEditingController();
  final meetingCommentController = TextEditingController();

  MeetingHistoryItem? _item;
  ReviewTab _tab = ReviewTab.book;
  ReadingStatus _status = ReadingStatus.finished;
  int? _bookRating;
  int? _meetingRating;
  bool _bookSaved = false;
  bool _meetingSent = false;
  bool _formFilled = false;
  bool _closed = false;
  bool _saving = false;
  List<String> _problems = const [];

  /// null after loading = no meeting with this id.
  MeetingHistoryItem? get item => _item;
  ReviewTab get tab => _tab;
  ReadingStatus get status => _status;
  int? get bookRating => _bookRating;
  int? get meetingRating => _meetingRating;
  bool get saving => _saving;
  List<String> get problems => _problems;

  bool get canReview {
    final m = _item?.meeting;
    return m != null && m.status != MeetingStatus.cancelled;
  }

  /// A meeting is rated after it took place.
  bool get canRateMeeting {
    final m = _item?.meeting;
    return m != null &&
        (m.status == MeetingStatus.done ||
            (m.status == MeetingStatus.planned && m.date.isBefore(_clock())));
  }

  /// Nothing left to do on the "Kitap" tab.
  bool get bookDone => _bookSaved;

  /// Nothing left to do on the "Buluşma" tab (or too early for it).
  bool get meetingDone => _meetingSent || !canRateMeeting;

  /// Share of the book read so far, 0 to 1; null without a page count.
  double? get progress {
    final pages = _item?.book.pages;
    if (pages == null) return null;
    final page = int.tryParse(currentPageController.text.trim()) ?? 0;
    return (page / pages).clamp(0.0, 1.0).toDouble();
  }

  @override
  Future<void> fetch() async {
    final item = await _store.meetingForMember(uid, meetingId);
    _item = item;
    // Saving one tab reloads every screen, this one too; what is typed on
    // the other tab must stay.
    if (item == null || _formFilled) return;
    final book = await _store.bookReviewFor(uid, item.book.id);
    final meeting = await _store.meetingReviewFor(uid, meetingId);
    if (_closed || _formFilled) return;
    _formFilled = true;
    if (book == null) {
      _status =
          canRateMeeting ? ReadingStatus.finished : ReadingStatus.reading;
    } else {
      _bookSaved = true;
      _status = book.input.status;
      _bookRating = book.input.rating;
      currentPageController.text = book.input.currentPage?.toString() ?? '';
      bookCommentController.text = book.input.comment ?? '';
    }
    if (meeting != null) {
      _meetingSent = !meeting.isDraft;
      _meetingRating = meeting.input.rating;
      meetingCommentController.text = meeting.input.comment ?? '';
    }
  }

  void setTab(ReviewTab value) {
    _tab = value;
    _problems = const [];
    notifyIfAlive();
  }

  void setStatus(ReadingStatus value) {
    _status = value;
    notifyIfAlive();
  }

  /// Tapping the chosen number again clears it (the rating is optional
  /// unless the book is finished).
  void setBookRating(int value) {
    _bookRating = _bookRating == value ? null : value;
    notifyIfAlive();
  }

  void setMeetingRating(int value) {
    _meetingRating = value;
    notifyIfAlive();
  }

  /// Redraws the progress bar while the page number is typed.
  void pageChanged() => notifyIfAlive();

  /// Saves the "Kitap" tab to the shelf. False = see [problems].
  Future<bool> saveBook() async {
    final book = _item?.book;
    if (book == null) return false;
    final pageText = currentPageController.text.trim();
    final input = BookReviewInput(
      bookId: book.id,
      status: _status,
      currentPage: _status == ReadingStatus.finished
          ? book.pages
          : int.tryParse(pageText),
      rating: _bookRating,
      comment: _textOrNull(bookCommentController),
    );
    return _save(input.problems(bookPages: book.pages), () async {
      await _store.saveBookReview(
        uid,
        book,
        input,
        source: BookReviewSource.club,
      );
      _bookSaved = true;
    });
  }

  /// Sends the "Buluşma" tab, or keeps it as a draft when the meeting has
  /// not taken place yet. False = see [problems].
  Future<bool> saveMeeting() async {
    final send = canRateMeeting;
    final input = MeetingReviewInput(
      meetingId: meetingId,
      rating: send ? _meetingRating : null,
      comment: _textOrNull(meetingCommentController),
    );
    return _save(input.problems(submitting: send), () async {
      if (send) {
        await _store.submitMeetingReview(uid, input);
        _meetingSent = true;
      } else if (!await _store.saveMeetingDraft(uid, input)) {
        throw ArgumentError('Bu buluşmayı zaten değerlendirdin.');
      }
    });
  }

  Future<bool> _save(
    List<String> problems,
    Future<void> Function() write,
  ) async {
    if (_saving) return false;
    _problems = problems;
    if (problems.isNotEmpty) {
      notifyIfAlive();
      return false;
    }
    _saving = true;
    notifyIfAlive();
    try {
      await write();
      sync.changed();
      return true;
    } on ArgumentError catch (e) {
      _problems = ['${e.message}'];
      return false;
    } catch (_) {
      _problems = const ['Kaydedilemedi. Tekrar dener misin?'];
      return false;
    } finally {
      _saving = false;
      notifyIfAlive();
    }
  }

  static String? _textOrNull(TextEditingController controller) {
    final text = controller.text.trim();
    return text.isEmpty ? null : text;
  }

  @override
  void dispose() {
    _closed = true;
    currentPageController.dispose();
    bookCommentController.dispose();
    meetingCommentController.dispose();
    super.dispose();
  }
}
