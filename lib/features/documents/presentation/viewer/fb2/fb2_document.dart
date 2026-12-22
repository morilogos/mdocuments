import 'package:reader_documents/features/documents/data/fb2/fb2_book.dart';
import 'package:reader_documents/features/documents/data/fb2/fb2_reader.dart';

import '../contract/document_viewer_controller.dart';

final class Fb2Document {
  Fb2Document(this.book)
    : sections = [
        for (final chapter in book.chapters)
          DocumentSection(title: chapter.title, depth: chapter.depth),
      ],
      _chapterItems = [
        for (final (index, block) in book.blocks.indexed)
          if (block is Fb2Title) index + titlePageItems,
      ];

  static Future<Fb2Document> read(String path) async =>
      Fb2Document(await Fb2Reader.read(path));

  static const titlePageItems = 1;

  final Fb2Book book;
  final List<DocumentSection> sections;
  final List<int> _chapterItems;

  int get itemCount => book.blocks.length + titlePageItems;

  Fb2Block? blockAt(int item) =>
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
