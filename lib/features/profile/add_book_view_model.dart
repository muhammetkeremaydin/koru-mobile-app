import 'package:flutter/widgets.dart';

import '../../app/data_sync.dart';
import '../../data/local/local_store.dart';
import '../../data/models/models.dart';
import '../../data/remote/book_catalog.dart';
import '../books/book_picker_view_model.dart';

/// 10 · Okuduğum kitabı ekle: a book read outside the club goes on the
/// member's shelf with a status, an optional rating, the month it was
/// finished and a comment ([BookReviewSource.personal]).
///
/// If the chosen book is already on the shelf, the form starts from what
/// was saved and saving updates it.
class AddBookViewModel extends ChangeNotifier {
  AddBookViewModel({
    required LocalStore store,
    required this.sync,
    required BookCatalog catalog,
    required this.uid,
    DateTime Function()? clock,
  })  : _store = store,
        _clock = clock ?? DateTime.now,
        picker = BookPickerViewModel(catalog: catalog, clock: clock) {
    final now = _clock();
    _finishedMonth = DateTime(now.year, now.month);
  }

  final LocalStore _store;
  final DateTime Function() _clock;
  final DataSync sync;
  final String uid;

  /// Search and manual entry; owned (and disposed) by this ViewModel.
  final BookPickerViewModel picker;

  final commentController = TextEditingController();
  final currentPageController = TextEditingController();

  ReadingStatus _status = ReadingStatus.finished;
  int? _rating;
  late DateTime _finishedMonth;
  bool _favorite = false;
  bool _wasFavorite = false;
  BookReview? _existing;
  bool _saving = false;
  List<String> _problems = const [];
  bool _disposed = false;

  ReadingStatus get status => _status;
  int? get rating => _rating;
  DateTime get finishedMonth => _finishedMonth;
  bool get favorite => _favorite;
  bool get saving => _saving;
  List<String> get problems => _problems;

  /// The latest month that can be picked as "Bitirdiğin tarih".
  DateTime get lastMonth {
    final now = _clock();
    return DateTime(now.year, now.month);
  }

  /// The chosen book is already on the shelf (the button says so).
  bool get alreadyOnShelf {
    final existing = _existing;
    return existing != null &&
        picker.selected?.bookId == existing.input.bookId;
  }

  /// Chooses a search result and loads what the shelf has for it.
  Future<void> choose(BookSearchResult result) async {
    final hadSavedForm = _existing != null;
    picker.select(result);
    _existing = null;
    _wasFavorite = false;
    final saved = await _store.bookReviewFor(uid, result.bookId);
    final fav = await _store.isFavorite(uid, result.bookId);
    if (_disposed || picker.selected?.bookId != result.bookId) return;
    _existing = saved;
    _wasFavorite = fav;
    _favorite = fav;
    if (saved == null && hadSavedForm) {
      // The form showed another shelf book; start this one clean.
      final now = _clock();
      _status = ReadingStatus.finished;
      _rating = null;
      _finishedMonth = DateTime(now.year, now.month);
      commentController.clear();
      currentPageController.clear();
    }
    if (saved != null) {
      final input = saved.input;
      _status = input.status;
      _rating = input.rating;
      commentController.text = input.comment ?? '';
      currentPageController.text = input.currentPage?.toString() ?? '';
      final f = input.finishedAt;
      if (f != null) _finishedMonth = DateTime(f.year, f.month);
    }
    _notify();
  }

  void setStatus(ReadingStatus value) {
    _status = value;
    _notify();
  }

  /// Tapping the chosen number again clears it (the rating is optional
  /// unless the book is finished).
  void setRating(int value) {
    _rating = _rating == value ? null : value;
    _notify();
  }

  void setFinishedMonth(DateTime month) {
    _finishedMonth = DateTime(month.year, month.month);
    _notify();
  }

  void toggleFavorite() {
    _favorite = !_favorite;
    _notify();
  }

  /// The finished date stored for the picked month: today if it is the
  /// current month, otherwise the first day of that month.
  DateTime _finishedAt() {
    final now = _clock();
    final m = _finishedMonth;
    return m.year == now.year && m.month == now.month ? now : m;
  }

  /// Saves to the shelf. Returns the saved book, or null when the form has
  /// problems (shown under the button) or saving failed.
  Future<Book?> save() async {
    if (_saving) return null;
    final book = picker.buildBook();
    if (book == null) {
      _problems = const [];
      _notify();
      return null;
    }
    final comment = commentController.text.trim();
    final pageText = currentPageController.text.trim();
    final input = BookReviewInput(
      bookId: book.id,
      status: _status,
      currentPage: _status == ReadingStatus.reading && pageText.isNotEmpty
          ? int.tryParse(pageText)
          : null,
      rating: _rating,
      comment: comment.isEmpty ? null : comment,
      finishedAt: _status == ReadingStatus.finished ? _finishedAt() : null,
    );
    final problems = input.problems(bookPages: book.pages);
    if (problems.isNotEmpty) {
      _problems = problems;
      _notify();
      return null;
    }
    _problems = const [];
    _saving = true;
    _notify();
    try {
      await _store.saveBookReview(
        uid,
        book,
        input,
        source: BookReviewSource.personal,
      );
      if (_favorite) {
        await _store.addFavorite(uid, book);
      } else if (_wasFavorite) {
        await _store.removeFavorite(uid, book.id);
      }
      _wasFavorite = _favorite;
      sync.changed();
      return book;
    } on ArgumentError catch (e) {
      _problems = ['${e.message}'];
      return null;
    } catch (_) {
      _problems = const ['Kaydedilemedi. Tekrar dener misin?'];
      return null;
    } finally {
      _saving = false;
      _notify();
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    picker.dispose();
    commentController.dispose();
    currentPageController.dispose();
    super.dispose();
  }
}
