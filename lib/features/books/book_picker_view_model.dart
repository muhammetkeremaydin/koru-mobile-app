import 'package:flutter/widgets.dart';

import '../../data/models/models.dart';
import '../../data/remote/book_catalog.dart';

/// Picks a book for screens 08 (Kitap öner) and 10 (Okuduğum kitabı ekle):
/// search Open Library, choose a result, or type the book by hand.
///
/// The search itself is exposed as a [Future] ([results]) so the panel
/// can render it with a FutureBuilder (week 6: HTTP, JSON, async UI).
/// Open Library misses many Turkish editions, so manual entry is a normal
/// path, not an error state.
class BookPickerViewModel extends ChangeNotifier {
  BookPickerViewModel({
    required BookCatalog catalog,
    DateTime Function()? clock,
  })  : _catalog = catalog,
        _clock = clock ?? DateTime.now;

  final BookCatalog _catalog;
  final DateTime Function() _clock;

  final queryController = TextEditingController();
  final titleController = TextEditingController();
  final authorController = TextEditingController();
  final pagesController = TextEditingController();

  static const int maxPages = 20000;

  Future<List<BookSearchResult>>? _results;
  String? _searchedFor;
  BookSearchResult? _selected;
  bool _manual = false;
  bool _attempted = false;

  /// The running or finished search; null before the first one.
  Future<List<BookSearchResult>>? get results => _results;

  /// The query of [results], for "… için sonuç yok".
  String? get searchedFor => _searchedFor;

  BookSearchResult? get selected => _selected;

  /// True after "Bulamadın mı? Elle gir".
  bool get manual => _manual;

  /// The title / author / pages fields have something to work with.
  bool get hasBook => _selected != null || _manual;

  void search() {
    final q = queryController.text.trim();
    if (q.isEmpty) return;
    final future = _catalog.search(q);
    // The FutureBuilder subscribes on the next frame; mark the error as
    // handled now so a fast failure is not reported as uncaught.
    future.ignore();
    _results = future;
    _searchedFor = q;
    _selected = null;
    notifyListeners();
  }

  void select(BookSearchResult result) {
    _selected = result;
    _manual = false;
    titleController.text = result.title;
    authorController.text = result.author;
    pagesController.text = result.pages?.toString() ?? '';
    notifyListeners();
  }

  /// Back to the result list (screen 10 folds it after a choice).
  void clearSelection() {
    _selected = null;
    notifyListeners();
  }

  void enterManually() {
    if (_selected != null) {
      // Start from the chosen book, but it becomes a hand-made one.
      _selected = null;
    } else if (titleController.text.isEmpty) {
      final q = _searchedFor ?? queryController.text.trim();
      if (q.isNotEmpty && normalizeIsbn(q) == null) titleController.text = q;
    }
    _manual = true;
    notifyListeners();
  }

  // Messages appear only after the first attempt to continue.

  String? get pickError => _attempted && !hasBook
      ? 'Önce listeden bir kitap seç ya da elle gir.'
      : null;

  String? get titleError =>
      _attempted && hasBook && titleController.text.trim().isEmpty
          ? 'Kitabın adını yaz.'
          : null;

  String? get authorError =>
      _attempted && hasBook && authorController.text.trim().isEmpty
          ? 'Yazarın adını yaz.'
          : null;

  String? get pagesError {
    if (!_attempted || !hasBook) return null;
    final raw = pagesController.text.trim();
    if (raw.isEmpty) return null;
    final n = int.tryParse(raw);
    return n == null || n < 1 || n > maxPages
        ? 'Sayfa sayısı 1 ile $maxPages arasında olmalı.'
        : null;
  }

  /// The chosen or typed book, or null (and the messages appear) if
  /// something is missing. Edits to a chosen result keep its Open Library
  /// id and cover.
  Book? buildBook() {
    _attempted = true;
    if (pickError != null ||
        titleError != null ||
        authorError != null ||
        pagesError != null) {
      notifyListeners();
      return null;
    }
    notifyListeners();
    final pagesText = pagesController.text.trim();
    final pages = pagesText.isEmpty ? null : int.parse(pagesText);
    final title = titleController.text.trim();
    final author = authorController.text.trim();
    final chosen = _selected;
    if (chosen != null) {
      return Book(
        id: chosen.bookId,
        title: title,
        author: author,
        pages: pages,
        isbn: chosen.isbn,
        coverUrl: chosen.coverUrl,
      );
    }
    final isbn = normalizeIsbn(_searchedFor ?? '');
    return Book(
      id: 'manual-${_clock().microsecondsSinceEpoch}',
      title: title,
      author: author,
      pages: pages,
      isbn: isbn,
    );
  }

  @override
  void dispose() {
    queryController.dispose();
    titleController.dispose();
    authorController.dispose();
    pagesController.dispose();
    super.dispose();
  }
}
