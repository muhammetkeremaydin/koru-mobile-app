import '../models/book_search_result.dart';

/// Where book metadata comes from. The app uses [OpenLibraryClient]; tests
/// pass a fake, so no screen depends on the network directly.
abstract interface class BookCatalog {
  /// Searches by title, author or ISBN. An empty query returns no results.
  /// Throws [BookCatalogException] when the search cannot be done.
  Future<List<BookSearchResult>> search(String query);
}

/// "978-975-07-1938-7" → "9789750719387"; null if [text] is not an ISBN.
String? normalizeIsbn(String text) {
  final compact = text.replaceAll(RegExp(r'[\s-]'), '').toUpperCase();
  final isIsbn10 = RegExp(r'^\d{9}[\dX]$').hasMatch(compact);
  final isIsbn13 = RegExp(r'^\d{13}$').hasMatch(compact);
  return isIsbn10 || isIsbn13 ? compact : null;
}

enum BookCatalogFailure { offline, timeout, server, badData }

/// A search that failed, with a message the screen can show as it is.
class BookCatalogException implements Exception {
  const BookCatalogException(this.failure, {this.statusCode});

  final BookCatalogFailure failure;
  final int? statusCode;

  String get message => switch (failure) {
        BookCatalogFailure.offline =>
          'Open Library\'ye ulaşılamadı. İnternet bağlantını kontrol et.',
        BookCatalogFailure.timeout =>
          'Open Library geç cevap verdi. Biraz sonra tekrar dene.',
        BookCatalogFailure.server =>
          'Open Library şu an cevap vermiyor (hata $statusCode).',
        BookCatalogFailure.badData =>
          'Open Library\'den gelen cevap okunamadı.',
      };

  @override
  String toString() => 'BookCatalogException($failure, $statusCode)';
}
