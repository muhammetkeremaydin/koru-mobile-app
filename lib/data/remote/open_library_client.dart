import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/book_search_result.dart';
import 'book_catalog.dart';

/// [BookCatalog] backed by the public Open Library search API
/// (https://openlibrary.org/dev/docs/api/search). No key is needed; the
/// API asks clients to send a User-Agent that names the app.
class OpenLibraryClient implements BookCatalog {
  OpenLibraryClient({
    http.Client? client,
    this.timeout = const Duration(seconds: 10),
  })  : _client = client ?? http.Client(),
        _ownsClient = client == null;

  final http.Client _client;
  final bool _ownsClient;
  final Duration timeout;

  static const _host = 'openlibrary.org';
  static const userAgent =
      'Koru/0.1 (github.com/muhammetkeremaydin/koru-mobile-app)';

  /// Only the fields the app shows; keeps the response small.
  static const _fields = 'key,title,author_name,first_publish_year,'
      'number_of_pages_median,isbn,cover_i';

  /// A query that is an ISBN-10 or ISBN-13 (dashes and spaces allowed)
  /// searches by ISBN, anything else is a free text search.
  static Uri searchUri(String query, {int limit = 10}) {
    final isbn = normalizeIsbn(query);
    return Uri.https(_host, '/search.json', {
      if (isbn != null) 'isbn': isbn else 'q': query.trim(),
      'fields': _fields,
      'limit': '$limit',
    });
  }

  @override
  Future<List<BookSearchResult>> search(String query) async {
    if (query.trim().isEmpty) return const [];
    final http.Response response;
    try {
      response = await _client.get(
        searchUri(query),
        headers: const {
          'User-Agent': userAgent,
          'Accept': 'application/json',
        },
      ).timeout(timeout);
    } on TimeoutException {
      throw const BookCatalogException(BookCatalogFailure.timeout);
    } on http.ClientException {
      throw const BookCatalogException(BookCatalogFailure.offline);
    }
    if (response.statusCode != 200) {
      throw BookCatalogException(
        BookCatalogFailure.server,
        statusCode: response.statusCode,
      );
    }
    try {
      return parseSearchResponse(utf8.decode(response.bodyBytes));
    } on FormatException {
      throw const BookCatalogException(BookCatalogFailure.badData);
    }
  }

  /// Closes the HTTP client if this object created it.
  void close() {
    if (_ownsClient) _client.close();
  }
}

/// Turns the body of search.json into results. Documents without a key or
/// a title are skipped; missing optional fields stay null. Throws
/// [FormatException] if the body is not the expected JSON object.
List<BookSearchResult> parseSearchResponse(String body) {
  final Object? decoded = jsonDecode(body);
  if (decoded case {'docs': final List<Object?> docs}) {
    return [
      for (final doc in docs)
        if (_parseDoc(doc) case final result?) result,
    ];
  }
  throw const FormatException('search.json: "docs" listesi yok');
}

BookSearchResult? _parseDoc(Object? doc) {
  if (doc is! Map<String, Object?>) return null;
  final key = doc['key'];
  final title = doc['title'];
  if (key is! String || title is! String || title.trim().isEmpty) return null;
  final authors = switch (doc['author_name']) {
    final List<Object?> names =>
      names.whereType<String>().where((n) => n.trim().isNotEmpty).toList(),
    _ => const <String>[],
  };
  final isbns = switch (doc['isbn']) {
    final List<Object?> list => list.whereType<String>().toList(),
    _ => const <String>[],
  };
  int? asInt(Object? v) => v is int ? v : null;
  final pages = asInt(doc['number_of_pages_median']);
  return BookSearchResult(
    workKey: key,
    title: title.trim(),
    authors: authors,
    firstPublishYear: asInt(doc['first_publish_year']),
    pages: pages != null && pages > 0 ? pages : null,
    // ISBN-13 is what is printed on new Turkish books; fall back to any.
    isbn: isbns.where((i) => i.length == 13).firstOrNull ?? isbns.firstOrNull,
    coverId: asInt(doc['cover_i']),
  );
}
