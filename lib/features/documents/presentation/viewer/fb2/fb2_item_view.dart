import 'package:flutter/widgets.dart';

import 'fb2_blocks.dart';
import 'fb2_document.dart';
import 'fb2_title_page.dart';

class Fb2ItemView extends StatelessWidget {
  const Fb2ItemView({
    required this.document,
    required this.item,
    required this.onOpenNote,
    super.key,
  });

  final Fb2Document document;
  final int item;
  final Fb2NoteOpener onOpenNote;

  @override
  Widget build(BuildContext context) {
    final block = document.blockAt(item);
    return block == null
        ? Fb2TitlePage(book: document.book)
        : Fb2BlockView(
            book: document.book,
            block: block,
            onOpenNote: onOpenNote,
          );
  }
}
