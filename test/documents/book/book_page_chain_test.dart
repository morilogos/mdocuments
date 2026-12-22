import 'package:flutter_test/flutter_test.dart';
import 'package:reader_documents/features/documents/presentation/viewer/book/book_reading_position.dart';
import 'package:reader_documents/features/documents/presentation/viewer/book/paged/book_page_chain.dart';

BookReadingPosition _at(int item) => BookReadingPosition(item: item, within: 0);

void main() {
  test('re-paginates following pages when a page grows', () {
    final chain = BookPageChain(10)..reset(0, BookReadingPosition.start);
    chain
      ..resolve(0, BookReadingPosition.start, _at(3))
      ..resolve(1, _at(3), _at(6))
      ..resolve(2, _at(6), chain.bookEnd);
    expect(chain.lastPage, 2);

    chain.resolve(0, BookReadingPosition.start, _at(2));

    expect(chain.spanOf(1), (start: _at(2), end: null));
    expect(chain.spanOf(2), isNull);
    expect(chain.lastPage, isNull);
    expect(chain.firstPage, 0);
  });

  test('a page laid out back from the end closes the book', () {
    final chain = BookPageChain(10)..resetToEnd(4);

    expect(chain.spanOf(4), (start: null, end: chain.bookEnd));
    expect(chain.lastPage, 4);
  });
}
