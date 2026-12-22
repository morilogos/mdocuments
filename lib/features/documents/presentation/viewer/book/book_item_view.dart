import 'package:flutter/widgets.dart';

import 'book_blocks.dart';
import 'book_document.dart';
import 'book_title_page.dart';

class BookItemView extends StatelessWidget {
  const BookItemView({
    required this.document,
    required this.item,
    required this.onOpenNote,
    super.key,
  });

  final BookDocument document;
  final int item;
  final BookNoteOpener onOpenNote;

  @override
  Widget build(BuildContext context) {
    final block = document.blockAt(item);
    return block == null
        ? BookTitlePage(book: document.book)
        : BookBlockView(
            book: document.book,
            block: block,
            onOpenNote: onOpenNote,
          );
  }
}
