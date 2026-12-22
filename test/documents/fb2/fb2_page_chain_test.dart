import 'package:flutter_test/flutter_test.dart';
import 'package:reader_documents/features/documents/presentation/viewer/fb2/fb2_reading_position.dart';
import 'package:reader_documents/features/documents/presentation/viewer/fb2/paged/fb2_page_chain.dart';

Fb2ReadingPosition _at(int item) => Fb2ReadingPosition(item: item, within: 0);

void main() {
  test('re-paginates following pages when a page grows', () {
    final chain = Fb2PageChain(10)..reset(0, Fb2ReadingPosition.start);
    chain
      ..resolve(0, Fb2ReadingPosition.start, _at(3))
      ..resolve(1, _at(3), _at(6))
      ..resolve(2, _at(6), chain.bookEnd);
    expect(chain.lastPage, 2);

    chain.resolve(0, Fb2ReadingPosition.start, _at(2));

    expect(chain.spanOf(1), (start: _at(2), end: null));
    expect(chain.spanOf(2), isNull);
    expect(chain.lastPage, isNull);
    expect(chain.firstPage, 0);
  });
}
