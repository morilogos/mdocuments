import 'dart:typed_data';

final class Fb2Style {
  const Fb2Style({
    this.emphasis = false,
    this.strong = false,
    this.strikethrough = false,
    this.code = false,
    this.superscript = false,
    this.subscript = false,
  });

  static const plain = Fb2Style();

  final bool emphasis;
  final bool strong;
  final bool strikethrough;
  final bool code;
  final bool superscript;
  final bool subscript;

  Fb2Style apply(String tag) => switch (tag) {
    'emphasis' => _copy(emphasis: true),
    'strong' => _copy(strong: true),
    'strikethrough' => _copy(strikethrough: true),
    'code' => _copy(code: true),
    'sup' => _copy(superscript: true),
    'sub' => _copy(subscript: true),
    _ => this,
  };

  Fb2Style _copy({
    bool? emphasis,
    bool? strong,
    bool? strikethrough,
    bool? code,
    bool? superscript,
    bool? subscript,
  }) => Fb2Style(
    emphasis: emphasis ?? this.emphasis,
    strong: strong ?? this.strong,
    strikethrough: strikethrough ?? this.strikethrough,
    code: code ?? this.code,
    superscript: superscript ?? this.superscript,
    subscript: subscript ?? this.subscript,
  );
}

sealed class Fb2Inline {
  const Fb2Inline(this.text);

  final String text;
}

final class Fb2Text extends Fb2Inline {
  const Fb2Text(super.text, [this.style = Fb2Style.plain]);

  final Fb2Style style;
}

final class Fb2NoteRef extends Fb2Inline {
  const Fb2NoteRef(super.text, this.noteId);

  final String noteId;
}

enum Fb2ParagraphRole { body, subtitle, verse, author }

sealed class Fb2Block {
  const Fb2Block();

  String get plainText => '';
}

final class Fb2Paragraph extends Fb2Block {
  const Fb2Paragraph(this.inlines, [this.role = Fb2ParagraphRole.body]);

  final List<Fb2Inline> inlines;
  final Fb2ParagraphRole role;

  @override
  String get plainText => inlines.map((inline) => inline.text).join();
}

final class Fb2Title extends Fb2Block {
  const Fb2Title(this.lines, {required this.depth, required this.chapter});

  final List<Fb2Paragraph> lines;
  final int depth;
  final int chapter;

  @override
  String get plainText => lines.map((line) => line.plainText.trim()).join(' ');
}

enum Fb2QuoteKind { epigraph, cite, poem }

final class Fb2Quote extends Fb2Block {
  const Fb2Quote(this.kind, this.blocks);

  final Fb2QuoteKind kind;
  final List<Fb2Block> blocks;

  @override
  String get plainText => blocks
      .map((block) => block.plainText)
      .where((text) => text.isNotEmpty)
      .join('\n');
}

final class Fb2Image extends Fb2Block {
  const Fb2Image(this.id);

  final String id;
}

final class Fb2Gap extends Fb2Block {
  const Fb2Gap();
}

final class Fb2Chapter {
  const Fb2Chapter({required this.title, required this.depth});

  final String title;
  final int depth;
}

final class Fb2Info {
  const Fb2Info({
    required this.title,
    required this.authors,
    required this.annotation,
    this.coverId,
    this.sequence,
  });

  final String title;
  final List<String> authors;
  final List<Fb2Block> annotation;
  final String? coverId;
  final String? sequence;
}

final class Fb2Book {
  const Fb2Book({
    required this.info,
    required this.blocks,
    required this.chapters,
    required this.notes,
    required this.images,
  });

  final Fb2Info info;
  final List<Fb2Block> blocks;
  final List<Fb2Chapter> chapters;
  final Map<String, List<Fb2Block>> notes;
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
