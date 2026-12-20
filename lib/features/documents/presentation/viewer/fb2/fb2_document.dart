import 'package:reader_documents/features/documents/data/fb2/fb2_book.dart';
import 'package:reader_documents/features/documents/data/fb2/fb2_reader.dart';

import '../common/text_section_anchors.dart';
import '../contract/document_viewer_controller.dart';

final class Fb2Document {
  Fb2Document(this.book)
    : anchors = TextSectionAnchors([
        for (final chapter in book.chapters)
          DocumentSection(title: chapter.title, depth: chapter.depth),
      ]);

  static Future<Fb2Document> read(String path) async =>
      Fb2Document(await Fb2Reader.read(path));

  final Fb2Book book;
  final TextSectionAnchors anchors;
}
