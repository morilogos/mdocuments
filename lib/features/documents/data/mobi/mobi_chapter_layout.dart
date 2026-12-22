import 'dart:math' as math;

import '../book/book.dart';
import 'mobi_body.dart';
import 'mobi_markup.dart';

final class _ChapterStart {
  const _ChapterStart(this.title, this.depth);

  final String title;
  final int depth;
}

final class MobiChapterLayout {
  MobiChapterLayout(MobiBody body, List<MobiContentsEntry> contents) {
    final starts = _fromContents(body, contents);
    if (starts.isEmpty) starts.addAll(_fromHeadings(body.entries));
    for (final (index, entry) in body.entries.indexed) {
      final start = starts[index];
      if (start == null) {
        blocks.add(_plain(entry));
      } else {
        _startChapter(entry, start);
      }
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
      if (body.anchors[entry.anchor] case final index?) {
        starts.putIfAbsent(index, () => _ChapterStart(entry.title, 0));
      }
    }
    return starts;
  }

  static Map<int, _ChapterStart> _fromHeadings(List<MobiEntry> entries) {
    final headings = [
      for (final (index, entry) in entries.indexed)
        if (MobiBody.isChapterHeading(entry.headingLevel))
          (index, entry.headingLevel!, entry.block.plainText),
    ];
    if (headings.isEmpty) return {};
    final top = headings.map((heading) => heading.$2).reduce(math.min);
    return {
      for (final (index, level, title) in headings)
        index: _ChapterStart(_singleLine(title), level - top),
    };
  }

  void _startChapter(MobiEntry entry, _ChapterStart start) {
    final chapter = chapters.length;
    chapters.add(
      BookChapter(title: _singleLine(start.title), depth: start.depth),
    );
    final block = entry.block;
    if (block is BookParagraph && _isTitle(entry, block, start)) {
      blocks.add(BookTitle([block], depth: start.depth, chapter: chapter));
      return;
    }
    blocks
      ..add(
        BookTitle(
          [
            BookParagraph([BookText(start.title)]),
          ],
          depth: start.depth,
          chapter: chapter,
        ),
      )
      ..add(_plain(entry));
  }

  static bool _isTitle(
    MobiEntry entry,
    BookParagraph block,
    _ChapterStart start,
  ) {
    if (entry.headingLevel != null) return true;
    final text = _normalized(block.plainText);
    final title = _normalized(start.title);
    if (text.isEmpty || title.isEmpty || text.length > _maxTitleLength) {
      return false;
    }
    return text.startsWith(title) || title.startsWith(text);
  }

  static BookBlock _plain(MobiEntry entry) => switch (entry.block) {
    BookParagraph(:final inlines) when entry.headingLevel != null =>
      BookParagraph(inlines, BookParagraphRole.subtitle),
    final block => block,
  };

  static String _normalized(String text) => _singleLine(text).toLowerCase();

  static String _singleLine(String text) =>
      text.replaceAll(_spaces, ' ').trim();
}
