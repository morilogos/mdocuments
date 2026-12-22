import 'dart:math' as math;
import 'dart:typed_data';

import '../book/book.dart';
import 'mobi_body.dart';
import 'mobi_decompressor.dart';
import 'mobi_header.dart';
import 'mobi_markup.dart';
import 'mobi_records.dart';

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
    final layout = _MobiChapterLayout(body, markup.contents);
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
    if (record == null || !_MobiImageSignature.matches(record)) return null;
    return Uint8List.fromList(record);
  }
}

abstract final class _MobiImageSignature {
  static const _signatures = [
    [0xFF, 0xD8, 0xFF],
    [0x89, 0x50, 0x4E, 0x47],
    [0x47, 0x49, 0x46, 0x38],
    [0x42, 0x4D],
  ];

  static bool matches(Uint8List bytes) => _signatures.any(
    (signature) =>
        bytes.length >= signature.length &&
        signature.indexed.every((entry) => bytes[entry.$1] == entry.$2),
  );
}

final class _ChapterStart {
  const _ChapterStart(this.title, this.depth, {required this.fromContents});

  final String title;
  final int depth;
  final bool fromContents;
}

final class _MobiChapterLayout {
  _MobiChapterLayout(MobiBody body, List<MobiContentsEntry> contents) {
    final starts = _fromContents(body, contents);
    if (starts.isEmpty) starts.addAll(_fromHeadings(body.entries));
    for (final (index, entry) in body.entries.indexed) {
      final start = starts[index];
      if (start != null && _title(entry, start)) continue;
      blocks.add(_plain(entry));
    }
  }

  static const _maxTitleLength = 200;
  static final _spaces = RegExp(r'\s+');

  final blocks = <BookBlock>[];
  final chapters = <BookChapter>[];

  static Map<int, _ChapterStart> _fromContents(
    MobiBody body,
    List<MobiContentsEntry> contents,
  ) {
    final starts = <int, _ChapterStart>{};
    for (final entry in contents) {
      final index = body.anchors[entry.anchor];
      if (index == null) continue;
      starts.putIfAbsent(
        index,
        () => _ChapterStart(entry.title, 0, fromContents: true),
      );
    }
    return starts;
  }

  static Map<int, _ChapterStart> _fromHeadings(List<MobiEntry> entries) {
    final levels = [
      for (final entry in entries)
        if (MobiBody.isChapterHeading(entry.headingLevel)) entry.headingLevel!,
    ];
    if (levels.isEmpty) return {};
    final top = levels.reduce(math.min);
    return {
      for (final (index, entry) in entries.indexed)
        if (MobiBody.isChapterHeading(entry.headingLevel))
          index: _ChapterStart(
            entry.block.plainText.trim(),
            entry.headingLevel! - top,
            fromContents: false,
          ),
    };
  }

  bool _title(MobiEntry entry, _ChapterStart start) {
    final block = entry.block;
    final chapter = chapters.length;
    final ownsTitle =
        block is BookParagraph &&
        (entry.headingLevel != null ||
            _sameTitle(block.plainText, start.title));
    chapters.add(
      BookChapter(
        title: _singleLine(start.title.isEmpty ? block.plainText : start.title),
        depth: start.depth,
      ),
    );
    if (ownsTitle) {
      blocks.add(BookTitle([block], depth: start.depth, chapter: chapter));
      return true;
    }
    blocks.add(
      BookTitle(
        [
          BookParagraph([BookText(start.title)]),
        ],
        depth: start.depth,
        chapter: chapter,
      ),
    );
    return !start.fromContents;
  }

  static BookBlock _plain(MobiEntry entry) => switch (entry.block) {
    BookParagraph(:final inlines) when entry.headingLevel != null =>
      BookParagraph(inlines, BookParagraphRole.subtitle),
    final block => block,
  };

  static bool _sameTitle(String text, String title) {
    final a = _normalized(text);
    final b = _normalized(title);
    if (a.isEmpty || b.isEmpty || a.length > _maxTitleLength) return false;
    return a == b || a.startsWith(b) || b.startsWith(a);
  }

  static String _normalized(String text) => _singleLine(text).toLowerCase();

  static String _singleLine(String text) =>
      text.replaceAll(_spaces, ' ').trim();
}
