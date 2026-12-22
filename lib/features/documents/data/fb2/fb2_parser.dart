import 'dart:convert';
import 'dart:typed_data';

import 'package:xml/xml.dart';

import '../book/book.dart';

final class Fb2Parser {
  Fb2Parser._(this._root);

  static const _noteBodies = {'notes', 'comments', 'footnotes'};
  static final _spaces = RegExp(r'\s+');

  static Book parse(String source) =>
      Fb2Parser._(XmlDocument.parse(source).rootElement)._book();

  final XmlElement _root;
  final _blocks = <BookBlock>[];
  final _chapters = <BookChapter>[];
  final _notes = <String, List<BookBlock>>{};
  final _images = <String, Uint8List>{};

  Book _book() {
    for (final binary in _children(_root, 'binary')) {
      final id = binary.getAttribute('id');
      if (id == null) continue;
      try {
        _images[id] = base64.decode(binary.innerText.replaceAll(_spaces, ''));
      } on FormatException {
        continue;
      }
    }
    for (final body in _children(_root, 'body')) {
      final name = body.getAttribute('name')?.toLowerCase();
      if (_noteBodies.contains(name)) {
        _readNotes(body);
      } else {
        _readBody(body);
      }
    }
    return Book(
      info: _info(),
      blocks: List.unmodifiable(_blocks),
      chapters: List.unmodifiable(_chapters),
      notes: Map.unmodifiable(_notes),
      images: Map.unmodifiable(_images),
    );
  }

  BookInfo _info() {
    final titleInfo = _first(_first(_root, 'description'), 'title-info');
    return BookInfo(
      title: _textOf(titleInfo, 'book-title'),
      authors: [
        for (final author in _children(titleInfo, 'author'))
          ?_authorName(author),
      ],
      annotation: _blocksOf(_first(titleInfo, 'annotation')),
      coverId: _imageId(_first(_first(titleInfo, 'coverpage'), 'image')),
      sequence: _sequence(_first(titleInfo, 'sequence')),
    );
  }

  String? _sequence(XmlElement? sequence) {
    final name = sequence?.getAttribute('name')?.trim() ?? '';
    final number = sequence?.getAttribute('number')?.trim() ?? '';
    if (name.isEmpty) return null;
    return number.isEmpty ? name : '$name · $number';
  }

  String? _authorName(XmlElement author) {
    final parts = [
      for (final tag in ['first-name', 'middle-name', 'last-name'])
        _textOf(author, tag),
    ].where((part) => part.isNotEmpty).join(' ');
    if (parts.isNotEmpty) return parts;
    final nickname = _textOf(author, 'nickname');
    return nickname.isEmpty ? null : nickname;
  }

  void _readBody(XmlElement body) {
    for (final child in body.childElements) {
      switch (child.localName) {
        case 'title':
          continue;
        case 'section':
          _readSection(child, 1);
        default:
          _blocks.addAll(_block(child));
      }
    }
  }

  void _readSection(XmlElement section, int depth) {
    for (final child in section.childElements) {
      switch (child.localName) {
        case 'title':
          final lines = _titleLines(child);
          if (lines.isEmpty) continue;
          final title = BookTitle(
            lines,
            depth: depth,
            chapter: _chapters.length,
          );
          _chapters.add(BookChapter(title: title.plainText, depth: depth));
          _blocks.add(title);
        case 'section':
          _readSection(child, depth + 1);
        default:
          _blocks.addAll(_block(child));
      }
    }
  }

  void _readNotes(XmlElement body) {
    for (final section in body.descendantElements) {
      if (section.localName != 'section') continue;
      final id = section.getAttribute('id');
      if (id == null) continue;
      _notes[id] = [
        for (final child in section.childElements)
          if (child.localName != 'title' && child.localName != 'section')
            ..._block(child),
      ];
    }
  }

  List<BookParagraph> _titleLines(XmlElement title) => [
    for (final line in title.childElements)
      if (line.localName == 'p') ?_paragraph(line, BookParagraphRole.body),
  ];

  List<BookBlock> _blocksOf(XmlElement? element) => element == null
      ? const []
      : [for (final child in element.childElements) ..._block(child)];

  List<BookBlock> _block(XmlElement element) => switch (element.localName) {
    'p' => [?_paragraph(element, BookParagraphRole.body)],
    'subtitle' => [?_paragraph(element, BookParagraphRole.subtitle)],
    'text-author' => [?_paragraph(element, BookParagraphRole.author)],
    'v' => [?_paragraph(element, BookParagraphRole.verse)],
    'empty-line' => const [BookGap()],
    'image' => [if (_imageId(element) case final id?) BookImage(id)],
    'epigraph' => [BookQuote(BookQuoteKind.epigraph, _blocksOf(element))],
    'cite' => [BookQuote(BookQuoteKind.cite, _blocksOf(element))],
    'poem' => [BookQuote(BookQuoteKind.poem, _blocksOf(element))],
    'stanza' => [..._blocksOf(element), const BookGap()],
    'title' => [
      for (final line in _titleLines(element))
        BookParagraph(line.inlines, BookParagraphRole.subtitle),
    ],
    'table' => [
      for (final row in element.descendantElements)
        if (row.localName == 'tr') ?_tableRow(row),
    ],
    'date' || 'binary' => const [],
    _ =>
      element.childElements.isEmpty
          ? [?_paragraph(element, BookParagraphRole.body)]
          : _blocksOf(element),
  };

  BookParagraph? _tableRow(XmlElement row) {
    final cells = [for (final cell in row.childElements) _clean(cell.innerText)]
        .where((cell) => cell.isNotEmpty);
    return cells.isEmpty ? null : BookParagraph([BookText(cells.join(' · '))]);
  }

  BookParagraph? _paragraph(XmlElement element, BookParagraphRole role) {
    final inlines = _trim(_inlines(element, BookStyle.plain));
    return inlines.isEmpty ? null : BookParagraph(inlines, role);
  }

  List<BookInline> _inlines(XmlElement element, BookStyle style) => [
    for (final node in element.children) ..._inline(node, style),
  ];

  List<BookInline> _inline(XmlNode node, BookStyle style) => switch (node) {
    XmlText(:final value) || XmlCDATA(:final value) when value.isNotEmpty => [
      BookText(value.replaceAll(_spaces, ' '), style),
    ],
    XmlElement() => _inlineElement(node, style),
    _ => const [],
  };

  List<BookInline> _inlineElement(XmlElement element, BookStyle style) {
    if (element.localName == 'a') {
      final href = _href(element);
      final text = _clean(element.innerText);
      if (href != null && href.startsWith('#') && text.isNotEmpty) {
        return [BookNoteRef(text, href.substring(1))];
      }
      return _inlines(element, style);
    }
    if (element.localName == 'image') return const [];
    return _inlines(element, style.apply(element.localName));
  }

  List<BookInline> _trim(List<BookInline> inlines) {
    final result = [...inlines];
    while (result.isNotEmpty &&
        result.first is BookText &&
        result.first.text.trim().isEmpty) {
      result.removeAt(0);
    }
    while (result.isNotEmpty &&
        result.last is BookText &&
        result.last.text.trim().isEmpty) {
      result.removeLast();
    }
    if (result.isEmpty) return result;
    if (result.first case BookText(:final text, :final style)) {
      result[0] = BookText(text.trimLeft(), style);
    }
    if (result.last case BookText(:final text, :final style)) {
      result[result.length - 1] = BookText(text.trimRight(), style);
    }
    return result;
  }

  String? _imageId(XmlElement? image) {
    final href = image == null ? null : _href(image);
    if (href == null || href.isEmpty) return null;
    return href.startsWith('#') ? href.substring(1) : href;
  }

  static String? _href(XmlElement element) {
    for (final attribute in element.attributes) {
      if (attribute.name.local == 'href') return attribute.value.trim();
    }
    return null;
  }

  static String _clean(String text) => text.replaceAll(_spaces, ' ').trim();

  static String _textOf(XmlElement? parent, String name) =>
      _clean(_first(parent, name)?.innerText ?? '');

  static XmlElement? _first(XmlElement? parent, String name) {
    if (parent == null) return null;
    for (final child in parent.childElements) {
      if (child.localName == name) return child;
    }
    return null;
  }

  static Iterable<XmlElement> _children(XmlElement? parent, String name) =>
      parent == null
      ? const []
      : parent.childElements.where((child) => child.localName == name);
}
