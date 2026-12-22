import 'dart:typed_data';

final class BookStyle {
  const BookStyle({
    this.emphasis = false,
    this.strong = false,
    this.strikethrough = false,
    this.code = false,
    this.superscript = false,
    this.subscript = false,
  });

  static const plain = BookStyle();

  final bool emphasis;
  final bool strong;
  final bool strikethrough;
  final bool code;
  final bool superscript;
  final bool subscript;

  BookStyle apply(String tag) => switch (tag) {
    'emphasis' => _copy(emphasis: true),
    'strong' => _copy(strong: true),
    'strikethrough' => _copy(strikethrough: true),
    'code' => _copy(code: true),
    'sup' => _copy(superscript: true),
    'sub' => _copy(subscript: true),
    _ => this,
  };

  BookStyle _copy({
    bool? emphasis,
    bool? strong,
    bool? strikethrough,
    bool? code,
    bool? superscript,
    bool? subscript,
  }) => BookStyle(
    emphasis: emphasis ?? this.emphasis,
    strong: strong ?? this.strong,
    strikethrough: strikethrough ?? this.strikethrough,
    code: code ?? this.code,
    superscript: superscript ?? this.superscript,
    subscript: subscript ?? this.subscript,
  );
}

sealed class BookInline {
  const BookInline(this.text);

  final String text;
}

final class BookText extends BookInline {
  const BookText(super.text, [this.style = BookStyle.plain]);

  final BookStyle style;
}

final class BookNoteRef extends BookInline {
  const BookNoteRef(super.text, this.noteId);

  final String noteId;
}

enum BookParagraphRole { body, subtitle, verse, author }

sealed class BookBlock {
  const BookBlock();

  String get plainText => '';
}

final class BookParagraph extends BookBlock {
  const BookParagraph(this.inlines, [this.role = BookParagraphRole.body]);

  final List<BookInline> inlines;
  final BookParagraphRole role;

  @override
  String get plainText => inlines.map((inline) => inline.text).join();
}

final class BookTitle extends BookBlock {
  const BookTitle(this.lines, {required this.depth, required this.chapter});

  final List<BookParagraph> lines;
  final int depth;
  final int chapter;

  @override
  String get plainText => lines.map((line) => line.plainText.trim()).join(' ');
}

enum BookQuoteKind { epigraph, cite, poem }

final class BookQuote extends BookBlock {
  const BookQuote(this.kind, this.blocks);

  final BookQuoteKind kind;
  final List<BookBlock> blocks;

  @override
  String get plainText => blocks
      .map((block) => block.plainText)
      .where((text) => text.isNotEmpty)
      .join('\n');
}

final class BookImage extends BookBlock {
  const BookImage(this.id);

  final String id;
}

final class BookGap extends BookBlock {
  const BookGap();
}

final class BookChapter {
  const BookChapter({required this.title, required this.depth});

  final String title;
  final int depth;
}

final class BookInfo {
  const BookInfo({
    required this.title,
    required this.authors,
    required this.annotation,
    this.coverId,
    this.sequence,
  });

  final String title;
  final List<String> authors;
  final List<BookBlock> annotation;
  final String? coverId;
  final String? sequence;
}

final class Book {
  const Book({
    required this.info,
    required this.blocks,
    required this.chapters,
    required this.notes,
    required this.images,
  });

  final BookInfo info;
  final List<BookBlock> blocks;
  final List<BookChapter> chapters;
  final Map<String, List<BookBlock>> notes;
  final Map<String, Uint8List> images;

  Uint8List? get cover {
    final id = info.coverId;
    return id == null ? null : images[id];
  }

  String excerpt(int maxChars) {
    final buffer = StringBuffer()
      ..writeln(info.title)
      ..writeln(info.authors.join(', '))
      ..writeln();
    for (final block in blocks) {
      if (buffer.length >= maxChars) break;
      if (block.plainText case final text when text.isNotEmpty) {
        buffer.writeln(text);
      }
    }
    final text = buffer.toString();
    return text.length > maxChars ? text.substring(0, maxChars) : text;
  }
}
