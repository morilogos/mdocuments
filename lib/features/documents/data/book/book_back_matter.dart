import 'book.dart';

abstract final class BookBackMatter {
  static final _endMarker = RegExp(
    r'\bend of (the|this) project gutenberg\b',
    caseSensitive: false,
  );

  static int startOf(List<BookBlock> blocks) {
    for (final (index, block) in blocks.indexed) {
      if (block is BookParagraph && _endMarker.hasMatch(block.plainText)) {
        return index;
      }
    }
    return blocks.length;
  }
}
