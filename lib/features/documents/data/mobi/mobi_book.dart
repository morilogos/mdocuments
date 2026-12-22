import 'dart:typed_data';

import '../book/book.dart';
import 'mobi_body.dart';
import 'mobi_chapter_layout.dart';
import 'mobi_header.dart';
import 'mobi_markup.dart';
import 'mobi_records.dart';
import 'mobi_signature.dart';
import 'mobi_text.dart';

abstract final class MobiBook {
  static const _coverId = 'mobi-cover';

  static Book read(Uint8List bytes) {
    final records = MobiRecords.parse(bytes);
    final header = MobiHeader.parse(records[0])..ensureReadable();
    final markup = MobiMarkup.of(
      MobiText.read(records, header),
      header.encoding,
    );
    final body = MobiBody.parse(
      markup.html,
      contentsAnchors: {for (final entry in markup.contents) entry.anchor},
    );
    final layout = MobiChapterLayout(body, markup.contents);
    final cover = _image(records, header.coverRecord);
    return Book(
      info: BookInfo(
        title: header.title,
        authors: header.authors,
        annotation: header.description.isEmpty
            ? const []
            : MobiBody.parse(header.description).blocks,
        coverId: cover == null ? null : _coverId,
      ),
      blocks: List.unmodifiable(layout.blocks),
      chapters: List.unmodifiable(layout.chapters),
      notes: Map.unmodifiable({
        for (final anchor in body.noteAnchors)
          if (body.anchorBlocks[anchor] case final block?) anchor: [block],
      }),
      images: Map.unmodifiable({
        for (final record in body.imageRecords)
          MobiBody.imageId(record): ?_image(
            records,
            header.imageRecord(record),
          ),
        _coverId: ?cover,
      }),
    );
  }

  static Uint8List? cover(Uint8List bytes) {
    final records = MobiRecords.parse(bytes);
    return _image(records, MobiHeader.parse(records[0]).coverRecord);
  }

  static Uint8List? _image(MobiRecords records, int? index) {
    final record = index == null ? null : records.tryAt(index);
    if (record == null || !MobiSignature.isImage(record)) return null;
    return Uint8List.fromList(record);
  }
}
