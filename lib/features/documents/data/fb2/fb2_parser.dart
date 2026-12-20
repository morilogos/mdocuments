import 'dart:convert';
import 'dart:typed_data';

import 'package:xml/xml.dart';

import 'fb2_book.dart';

final class Fb2Parser {
  Fb2Parser._(this._root);

  static const _noteBodies = {'notes', 'comments', 'footnotes'};
  static final _spaces = RegExp(r'\s+');

  static Fb2Book parse(String source) =>
      Fb2Parser._(XmlDocument.parse(source).rootElement)._book();

  final XmlElement _root;
  final _blocks = <Fb2Block>[];
  final _chapters = <Fb2Chapter>[];
  final _notes = <String, List<Fb2Block>>{};
  final _images = <String, Uint8List>{};

  Fb2Book _book() {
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
    return Fb2Book(
      info: _info(),
      blocks: List.unmodifiable(_blocks),
      chapters: List.unmodifiable(_chapters),
      notes: Map.unmodifiable(_notes),
      images: Map.unmodifiable(_images),
    );
  }

  Fb2Info _info() {
    final titleInfo = _first(_first(_root, 'description'), 'title-info');
    return Fb2Info(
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
          final title = Fb2Title(
            lines,
            depth: depth,
            chapter: _chapters.length,
          );
          _chapters.add(Fb2Chapter(title: title.plainText, depth: depth));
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

  List<Fb2Paragraph> _titleLines(XmlElement title) => [
    for (final line in title.childElements)
      if (line.localName == 'p') ?_paragraph(line, Fb2ParagraphRole.body),
  ];

  List<Fb2Block> _blocksOf(XmlElement? element) => element == null
      ? const []
      : [for (final child in element.childElements) ..._block(child)];

  List<Fb2Block> _block(XmlElement element) => switch (element.localName) {
    'p' => [?_paragraph(element, Fb2ParagraphRole.body)],
    'subtitle' => [?_paragraph(element, Fb2ParagraphRole.subtitle)],
    'text-author' => [?_paragraph(element, Fb2ParagraphRole.author)],
    'v' => [?_paragraph(element, Fb2ParagraphRole.verse)],
    'empty-line' => const [Fb2Gap()],
    'image' => [if (_imageId(element) case final id?) Fb2Image(id)],
    'epigraph' => [Fb2Quote(Fb2QuoteKind.epigraph, _blocksOf(element))],
    'cite' => [Fb2Quote(Fb2QuoteKind.cite, _blocksOf(element))],
    'poem' => [Fb2Quote(Fb2QuoteKind.poem, _blocksOf(element))],
    'stanza' => [..._blocksOf(element), const Fb2Gap()],
    'title' => [
      for (final line in _titleLines(element))
        Fb2Paragraph(line.inlines, Fb2ParagraphRole.subtitle),
    ],
    'table' => [
      for (final row in element.descendantElements)
        if (row.localName == 'tr') ?_tableRow(row),
    ],
    'date' || 'binary' => const [],
    _ =>
      element.childElements.isEmpty
          ? [?_paragraph(element, Fb2ParagraphRole.body)]
          : _blocksOf(element),
  };

  Fb2Paragraph? _tableRow(XmlElement row) {
    final cells = [for (final cell in row.childElements) _clean(cell.innerText)]
        .where((cell) => cell.isNotEmpty);
    return cells.isEmpty ? null : Fb2Paragraph([Fb2Text(cells.join(' · '))]);
  }

  Fb2Paragraph? _paragraph(XmlElement element, Fb2ParagraphRole role) {
    final inlines = _trim(_inlines(element, Fb2Style.plain));
    return inlines.isEmpty ? null : Fb2Paragraph(inlines, role);
  }

  List<Fb2Inline> _inlines(XmlElement element, Fb2Style style) => [
    for (final node in element.children) ..._inline(node, style),
  ];

  List<Fb2Inline> _inline(XmlNode node, Fb2Style style) => switch (node) {
    XmlText(:final value) || XmlCDATA(:final value) when value.isNotEmpty => [
      Fb2Text(value.replaceAll(_spaces, ' '), style),
    ],
    XmlElement() => _inlineElement(node, style),
    _ => const [],
  };

  List<Fb2Inline> _inlineElement(XmlElement element, Fb2Style style) {
    if (element.localName == 'a') {
      final href = _href(element);
      final text = _clean(element.innerText);
      if (href != null && href.startsWith('#') && text.isNotEmpty) {
        return [Fb2NoteRef(text, href.substring(1))];
      }
      return _inlines(element, style);
    }
    if (element.localName == 'image') return const [];
    return _inlines(element, style.apply(element.localName));
  }

  List<Fb2Inline> _trim(List<Fb2Inline> inlines) {
    final result = [...inlines];
    while (result.isNotEmpty &&
        result.first is Fb2Text &&
        result.first.text.trim().isEmpty) {
      result.removeAt(0);
    }
    while (result.isNotEmpty &&
        result.last is Fb2Text &&
        result.last.text.trim().isEmpty) {
      result.removeLast();
    }
    if (result.isEmpty) return result;
    if (result.first case Fb2Text(:final text, :final style)) {
      result[0] = Fb2Text(text.trimLeft(), style);
    }
    if (result.last case Fb2Text(:final text, :final style)) {
      result[result.length - 1] = Fb2Text(text.trimRight(), style);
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
