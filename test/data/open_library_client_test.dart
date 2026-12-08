import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:koru/data/remote/book_catalog.dart';
import 'package:koru/data/remote/open_library_client.dart';

// A trimmed search.json answer with the fields the app asks for.
const _body = '''
{
  "numFound": 3,
  "docs": [
    {
      "key": "/works/OL5735363W",
      "title": "Puslu Kıtalar Atlası",
      "author_name": ["İhsan Oktay Anar"],
      "first_publish_year": 1995,
      "number_of_pages_median": 238,
      "isbn": ["9754700116", "9789754700114"],
      "cover_i": 8231856
    },
    {
      "key": "/works/OL2W",
      "title": "Kitab-ül Hiyel"
    },
    { "key": "/works/OL3W" }
  ]
}
''';

http.Response _utf8(String body, int status) => http.Response.bytes(
      utf8.encode(body),
      status,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );

void main() {
  group('normalizeIsbn', () {
    test('accepts ISBN-10 and ISBN-13 with dashes or spaces', () {
      expect(normalizeIsbn('978-975-470-011-4'), '9789754700114');
      expect(normalizeIsbn('975 470 011 x'), '975470011X');
    });

    test('anything else is not an ISBN', () {
      expect(normalizeIsbn('puslu kıtalar'), isNull);
      expect(normalizeIsbn('12345'), isNull);
    });
  });

  group('searchUri', () {
    test('free text goes to q, with only the needed fields', () {
      final uri = OpenLibraryClient.searchUri('  puslu kıtalar ');
      expect(uri.host, 'openlibrary.org');
      expect(uri.path, '/search.json');
      expect(uri.queryParameters['q'], 'puslu kıtalar');
      expect(uri.queryParameters['fields'], contains('cover_i'));
      expect(uri.queryParameters['limit'], '10');
    });

    test('an ISBN is searched as isbn', () {
      final uri = OpenLibraryClient.searchUri('978-975-470-011-4');
      expect(uri.queryParameters['isbn'], '9789754700114');
      expect(uri.queryParameters.containsKey('q'), isFalse);
    });
  });

  group('parseSearchResponse', () {
    test('reads the documents and skips the ones without a title', () {
      final results = parseSearchResponse(_body);
      expect(results, hasLength(2));
      final first = results.first;
      expect(first.title, 'Puslu Kıtalar Atlası');
      expect(first.author, 'İhsan Oktay Anar');
      expect(first.firstPublishYear, 1995);
      expect(first.pages, 238);
      expect(first.isbn, '9789754700114', reason: 'ISBN-13 preferred');
      expect(first.bookId, 'ol-OL5735363W');
      expect(first.coverUrl,
          'https://covers.openlibrary.org/b/id/8231856-M.jpg');
      expect(first.summary, 'İhsan Oktay Anar · 1995 · 238 s.');

      final second = results[1];
      expect(second.author, 'Bilinmeyen yazar');
      expect(second.pages, isNull);
      expect(second.coverUrl, isNull);
    });

    test('a book from the list becomes a Book with the same id', () {
      final book = parseSearchResponse(_body).first.toBook();
      expect(book.id, 'ol-OL5735363W');
      expect(book.pages, 238);
      expect(book.coverUrl, isNotNull);
    });

    test('a body without docs is a FormatException', () {
      expect(() => parseSearchResponse('{"error": "x"}'),
          throwsFormatException);
      expect(() => parseSearchResponse('not json'), throwsFormatException);
    });
  });

  group('search', () {
    test('sends the User-Agent and decodes Turkish text', () async {
      late http.Request sent;
      final client = OpenLibraryClient(
        client: MockClient((request) async {
          sent = request;
          return _utf8(_body, 200);
        }),
      );
      final results = await client.search('puslu');
      expect(sent.headers['User-Agent'], OpenLibraryClient.userAgent);
      expect(results.first.title, 'Puslu Kıtalar Atlası');
    });

    test('an empty query makes no request', () async {
      var calls = 0;
      final client = OpenLibraryClient(
        client: MockClient((request) async {
          calls++;
          return _utf8(_body, 200);
        }),
      );
      expect(await client.search('   '), isEmpty);
      expect(calls, 0);
    });

    test('a server error becomes BookCatalogException.server', () async {
      final client = OpenLibraryClient(
        client: MockClient((request) async => http.Response('', 503)),
      );
      await expectLater(
        client.search('x'),
        throwsA(isA<BookCatalogException>()
            .having((e) => e.failure, 'failure', BookCatalogFailure.server)
            .having((e) => e.message, 'message', contains('503'))),
      );
    });

    test('no connection becomes offline', () async {
      final client = OpenLibraryClient(
        client: MockClient(
            (request) async => throw http.ClientException('no network')),
      );
      await expectLater(
        client.search('x'),
        throwsA(isA<BookCatalogException>().having(
            (e) => e.failure, 'failure', BookCatalogFailure.offline)),
      );
    });

    test('a slow answer becomes timeout', () async {
      final client = OpenLibraryClient(
        timeout: const Duration(milliseconds: 20),
        client: MockClient((request) async {
          await Future<void>.delayed(const Duration(milliseconds: 300));
          return _utf8(_body, 200);
        }),
      );
      await expectLater(
        client.search('x'),
        throwsA(isA<BookCatalogException>().having(
            (e) => e.failure, 'failure', BookCatalogFailure.timeout)),
      );
    });

    test('broken JSON becomes badData', () async {
      final client = OpenLibraryClient(
        client: MockClient((request) async => _utf8('<html>', 200)),
      );
      await expectLater(
        client.search('x'),
        throwsA(isA<BookCatalogException>().having(
            (e) => e.failure, 'failure', BookCatalogFailure.badData)),
      );
    });
  });
}
