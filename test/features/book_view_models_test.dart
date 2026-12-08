import 'package:flutter_test/flutter_test.dart';
import 'package:koru/app/data_sync.dart';
import 'package:koru/data/local/demo_seed.dart';
import 'package:koru/data/local/sqlite_local_store.dart';
import 'package:koru/data/models/models.dart';
import 'package:koru/data/remote/book_catalog.dart';
import 'package:koru/features/books/book_picker_view_model.dart';
import 'package:koru/features/profile/add_book_view_model.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../helpers/fake_book_catalog.dart';

void main() {
  final now = DateTime(2026, 12, 8, 11);

  group('BookPickerViewModel', () {
    late FakeBookCatalog catalog;
    late BookPickerViewModel vm;

    setUp(() {
      catalog = FakeBookCatalog();
      vm = BookPickerViewModel(catalog: catalog, clock: () => now);
    });

    tearDown(() => vm.dispose());

    test('search, choose, and the book keeps the Open Library id', () async {
      vm.queryController.text = ' puslu ';
      vm.search();
      expect(catalog.queries, ['puslu']);
      final results = await vm.results!;
      vm.select(results.first);
      expect(vm.titleController.text, 'Puslu Kıtalar Atlası');
      expect(vm.pagesController.text, '238');

      vm.titleController.text = 'Puslu Kıtalar Atlası (YKY)';
      final book = vm.buildBook()!;
      expect(book.id, 'ol-OL1W');
      expect(book.title, 'Puslu Kıtalar Atlası (YKY)');
      expect(book.isbn, '9789754700114');
    });

    test('nothing chosen: no book and a message', () {
      expect(vm.pickError, isNull, reason: 'no message before trying');
      expect(vm.buildBook(), isNull);
      expect(vm.pickError, isNotNull);
    });

    test('a new search clears the choice', () async {
      vm.queryController.text = 'puslu';
      vm.search();
      vm.select((await vm.results!).first);
      vm.queryController.text = 'anar';
      vm.search();
      expect(vm.selected, isNull);
      expect(vm.searchedFor, 'anar');
    });

    test('manual entry starts from the query and checks the fields', () {
      vm.queryController.text = 'Saatleri Ayarlama Enstitüsü';
      vm.search();
      vm.enterManually();
      expect(vm.titleController.text, 'Saatleri Ayarlama Enstitüsü');

      expect(vm.buildBook(), isNull);
      expect(vm.authorError, isNotNull);

      vm.authorController.text = 'Ahmet Hamdi Tanpınar';
      vm.pagesController.text = '0';
      expect(vm.buildBook(), isNull);
      expect(vm.pagesError, isNotNull);

      vm.pagesController.text = '382';
      final book = vm.buildBook()!;
      expect(book.id, startsWith('manual-'));
      expect(book.pages, 382);
      expect(book.coverUrl, isNull);
    });

    test('an ISBN search that found nothing keeps the ISBN, not the title',
        () {
      vm.queryController.text = '978-975-08-0145-1';
      vm.search();
      vm.enterManually();
      expect(vm.titleController.text, isEmpty);
      vm.titleController.text = 'Bir Kitap';
      vm.authorController.text = 'Bir Yazar';
      expect(vm.buildBook()!.isbn, '9789750801451');
    });

    test('a failed search reaches the FutureBuilder as the error', () async {
      catalog.error =
          const BookCatalogException(BookCatalogFailure.offline);
      vm.queryController.text = 'puslu';
      vm.search();
      await expectLater(vm.results!, throwsA(isA<BookCatalogException>()));
    });
  });

  group('AddBookViewModel', () {
    late SqliteLocalStore store;
    late DataSync sync;
    late AddBookViewModel vm;

    setUpAll(sqfliteFfiInit);

    setUp(() async {
      store = await SqliteLocalStore.open(
        factory: databaseFactoryFfi,
        path: inMemoryDatabasePath,
        clock: () => now,
      );
      await seedDemoData(store, now: now);
      sync = DataSync();
      vm = AddBookViewModel(
        store: store,
        sync: sync,
        catalog: FakeBookCatalog(),
        uid: 'demo-efe',
        clock: () => now,
      );
    });

    tearDown(() async {
      vm.dispose();
      sync.dispose();
      await store.close();
    });

    test('a finished book needs a rating', () async {
      await vm.choose(FakeBookCatalog.sample.first);
      expect(await vm.save(), isNull);
      expect(vm.problems, contains('Kitabı bitirdiysen bir puan ver.'));
    });

    test('saves a personal book with favorite and tells the screens',
        () async {
      var told = 0;
      sync.addListener(() => told++);
      await vm.choose(FakeBookCatalog.sample.first);
      vm
        ..setRating(7)
        ..setFinishedMonth(DateTime(2026, 10))
        ..toggleFavorite();
      vm.commentController.text = '  Kısa ama akılda kalan bir yolculuk. ';

      final book = await vm.save();
      expect(book?.id, 'ol-OL1W');
      expect(told, 1);

      final saved = await store.bookReviewFor('demo-efe', 'ol-OL1W');
      expect(saved?.source, BookReviewSource.personal);
      expect(saved?.input.rating, 7);
      expect(saved?.input.comment, 'Kısa ama akılda kalan bir yolculuk.');
      expect(saved?.input.finishedAt, DateTime(2026, 10));
      expect(await store.isFavorite('demo-efe', 'ol-OL1W'), isTrue);
    });

    test('this month as finished date stores today', () async {
      await vm.choose(FakeBookCatalog.sample.first);
      vm.setRating(9);
      await vm.save();
      final saved = await store.bookReviewFor('demo-efe', 'ol-OL1W');
      expect(saved?.input.finishedAt, now);
    });

    test('tapping the same rating again clears it', () {
      vm.setRating(4);
      vm.setRating(4);
      expect(vm.rating, isNull);
    });

    test('reading: rating optional, page above the book is refused',
        () async {
      await vm.choose(FakeBookCatalog.sample.first);
      vm.setStatus(ReadingStatus.reading);
      vm.currentPageController.text = '300';
      expect(await vm.save(), isNull);
      expect(vm.problems.single, contains('238 sayfa'));

      vm.currentPageController.text = '120';
      expect(await vm.save(), isNotNull);
      final saved = await store.bookReviewFor('demo-efe', 'ol-OL1W');
      expect(saved?.input.status, ReadingStatus.reading);
      expect(saved?.input.currentPage, 120);
      expect(saved?.input.finishedAt, isNull);
    });

    test('choosing a book on the shelf loads it; another one starts clean',
        () async {
      await vm.choose(FakeBookCatalog.sample.first);
      vm
        ..setRating(6)
        ..toggleFavorite();
      await vm.save();

      final again = AddBookViewModel(
        store: store,
        sync: sync,
        catalog: FakeBookCatalog(),
        uid: 'demo-efe',
        clock: () => now,
      );
      addTearDown(again.dispose);
      await again.choose(FakeBookCatalog.sample.first);
      expect(again.alreadyOnShelf, isTrue);
      expect(again.rating, 6);
      expect(again.favorite, isTrue);

      await again.choose(FakeBookCatalog.sample[1]);
      expect(again.alreadyOnShelf, isFalse);
      expect(again.rating, isNull);
      expect(again.favorite, isFalse);
    });

    test('un-favoriting a saved book removes the favorite', () async {
      await vm.choose(FakeBookCatalog.sample.first);
      vm
        ..setRating(8)
        ..toggleFavorite();
      await vm.save();
      expect(await store.isFavorite('demo-efe', 'ol-OL1W'), isTrue);

      vm.toggleFavorite();
      await vm.save();
      expect(await store.isFavorite('demo-efe', 'ol-OL1W'), isFalse);
    });
  });
}
