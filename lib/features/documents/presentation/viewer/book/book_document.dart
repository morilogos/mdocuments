import 'package:reader_documents/features/documents/data/book/book.dart';
import 'package:reader_documents/features/documents/data/book/book_back_matter.dart';
import 'package:reader_documents/features/documents/data/book/book_reader.dart';

import '../contract/document_viewer_controller.dart';
import 'book_reading_position.dart';

final class BookDocument {
  BookDocument(this.book)
    : sections = [
        for (final chapter in book.chapters)
          DocumentSection(title: chapter.title, depth: chapter.depth),
      ],
      _chapterItems = [
        for (final (index, block) in book.blocks.indexed)
          if (block is BookTitle) index + titlePageItems,
      ],
      _contentEnd = BookBackMatter.startOf(book.blocks) + titlePageItems;

  static Future<BookDocument> read(BookReader reader, String path) async =>
      BookDocument(await reader.read(path));

  static const titlePageItems = 1;

  final Book book;
  final List<DocumentSection> sections;
  final List<int> _chapterItems;
  final int _contentEnd;

  bool showsEnd(BookReadingPosition visibleEnd) =>
      visibleEnd.item >= _contentEnd;

  int get itemCount => book.blocks.length + titlePageItems;

  BookBlock? blockAt(int item) =>
      item < titlePageItems ? null : book.blocks[item - titlePageItems];

  int itemOfChapter(int chapter) => _chapterItems[chapter];

  bool startsChapter(int item) {
    final chapter = chapterAt(item);
    return chapter != null && _chapterItems[chapter] == item;
  }

  int? chapterAt(int item) {
    var low = 0;
    var high = _chapterItems.length - 1;
    int? found;
    while (low <= high) {
      final middle = (low + high) ~/ 2;
      if (_chapterItems[middle] <= item) {
        found = middle;
        low = middle + 1;
      } else {
        high = middle - 1;
      }
    }
    return found;
  }
}
