import 'book.dart';

/// One hit of a book search (Open Library), before the member picks it.
class BookSearchResult {
  const BookSearchResult({
    required this.workKey,
    required this.title,
    this.authors = const [],
    this.firstPublishYear,
    this.pages,
    this.isbn,
    this.coverId,
  });

  /// Open Library work key, e.g. "/works/OL45804W".
  final String workKey;
  final String title;
  final List<String> authors;
  final int? firstPublishYear;

  /// Median page count over the editions Open Library knows.
  final int? pages;
  final String? isbn;
  final int? coverId;

  static const unknownAuthor = 'Bilinmeyen yazar';

  String get author => authors.isEmpty ? unknownAuthor : authors.join(', ');

  /// Stable id, so suggesting or adding the same book twice points to one
  /// row: "ol-OL45804W".
  String get bookId => 'ol-${workKey.split('/').last}';

  String? get coverUrl => coverId == null
      ? null
      : 'https://covers.openlibrary.org/b/id/$coverId-M.jpg';

  /// "İhsan Oktay Anar · 1995 · 238 s." for the result list.
  String get summary => [
        author,
        if (firstPublishYear != null) '$firstPublishYear',
        if (pages != null) '$pages s.',
      ].join(' · ');

  Book toBook() => Book(
        id: bookId,
        title: title,
        author: author,
        pages: pages,
        isbn: isbn,
        coverUrl: coverUrl,
      );
}
