import 'package:koru/data/models/models.dart';
import 'package:koru/data/remote/book_catalog.dart';

/// [BookCatalog] for tests: answers every search with [results], or throws
/// [error] when it is set. No network.
class FakeBookCatalog implements BookCatalog {
  FakeBookCatalog({List<BookSearchResult>? results, this.error})
      : results = results ?? sample;

  List<BookSearchResult> results;
  BookCatalogException? error;
  final List<String> queries = [];

  static const sample = [
    BookSearchResult(
      workKey: '/works/OL1W',
      title: 'Puslu Kıtalar Atlası',
      authors: ['İhsan Oktay Anar'],
      firstPublishYear: 1995,
      pages: 238,
      isbn: '9789754700114',
    ),
    BookSearchResult(
      workKey: '/works/OL2W',
      title: 'Kitab-ül Hiyel',
      authors: ['İhsan Oktay Anar'],
      firstPublishYear: 1996,
    ),
  ];

  @override
  Future<List<BookSearchResult>> search(String query) async {
    queries.add(query);
    final e = error;
    if (e != null) throw e;
    return results;
  }
}
