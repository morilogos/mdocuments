import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as html;

import '../book/book.dart';
import 'mobi_markup.dart';

final class MobiEntry {
  const MobiEntry(this.block, {this.headingLevel});

  final BookBlock block;
  final int? headingLevel;
}

final class MobiBody {
  MobiBody._(this._contentsAnchors);

  factory MobiBody.parse(
    String markup, {
    Set<String> contentsAnchors = const {},
  }) {
    final body = MobiBody._(contentsAnchors);
    final document = html.parse(markup);
    final root = document.body ?? document.documentElement;
    if (root != null) body._children(root, BookStyle.plain);
    body._flush();
    return body;
  }

  static const imagePrefix = 'mobi-image-';

  static const _blockTags = {
    'address',
    'article',
    'body',
    'caption',
    'center',
    'dd',
    'div',
    'dl',
    'dt',
    'figcaption',
    'figure',
    'html',
    'li',
    'ol',
    'p',
    'pre',
    'section',
    'table',
    'tbody',
    'thead',
    'tfoot',
    'tr',
    'ul',
  };
  static const _skippedTags = {
    'guide',
    'head',
    'reference',
    'script',
    'style',
    'title',
  };
  static const _cellTags = {'td', 'th'};
  static const _inlineStyles = {
    'b': 'strong',
    'strong': 'strong',
    'i': 'emphasis',
    'em': 'emphasis',
    'cite': 'emphasis',
    'dfn': 'emphasis',
    'var': 'emphasis',
    's': 'strikethrough',
    'strike': 'strikethrough',
    'del': 'strikethrough',
    'code': 'code',
    'tt': 'code',
    'kbd': 'code',
    'samp': 'code',
    'sup': 'sup',
    'sub': 'sub',
  };
  static const _imageAttributes = ['recindex', 'hirecindex', 'lorecindex'];
  static const _maxChapterHeading = 3;
  static final _heading = RegExp(r'^h([1-6])$');
  static final _bracketedLabel = RegExp(
    r'^[\[({]\s*(\d{1,4}|[*†‡§]{1,3})\s*[\])}]$',
  );
  static final _symbolLabel = RegExp(r'^[*†‡§]{1,3}$');
  static final _numberLabel = RegExp(r'^\d{1,4}$');
  static const _maxLineBreaks = 2;
  static final _spaces = RegExp(r'\s+');

  final Set<String> _contentsAnchors;
  final entries = <MobiEntry>[];
  final anchors = <String, int>{};
  final anchorBlocks = <String, BookBlock>{};
  final imageRecords = <int>{};
  final noteAnchors = <String>{};
  final _pendingAnchors = <String>[];
  final _quotes = <List<BookBlock>>[];
  var _inlines = <BookInline>[];
  var _lastPosition = -1;

  List<BookBlock> get blocks => [for (final entry in entries) entry.block];

  static String imageId(int record) => '$imagePrefix$record';

  static bool isChapterHeading(int? level) =>
      level != null && level <= _maxChapterHeading;

  void _children(dom.Element element, BookStyle style) {
    for (final node in element.nodes) {
      switch (node) {
        case dom.Element():
          _element(node, style);
        case dom.Text(:final data):
          _text(data, style);
        default:
          break;
      }
    }
  }

  void _element(dom.Element element, BookStyle style) {
    final tag = element.localName ?? '';
    if (_skippedTags.contains(tag)) return;
    switch (tag) {
      case 'br':
        _lineBreak(style);
        return;
      case 'hr':
        _flush();
        _add(const BookGap());
        return;
      case 'img':
        _image(element);
        return;
      case 'a':
        _link(element, style);
        return;
      case 'blockquote':
        _quote(element, style);
        return;
    }
    final level = int.tryParse(_heading.firstMatch(tag)?.group(1) ?? '');
    if (level != null) {
      _flush();
      _children(element, style);
      _flush(headingLevel: _quotes.isEmpty ? level : null);
    } else if (_blockTags.contains(tag)) {
      _flush();
      _children(element, style);
      _flush();
    } else {
      _children(element, style.apply(_inlineStyles[tag] ?? ''));
      if (_cellTags.contains(tag)) _text(' ', style);
    }
  }

  void _quote(dom.Element element, BookStyle style) {
    _flush();
    _quotes.add([]);
    _children(element, style);
    _flush();
    final blocks = _quotes.removeLast();
    if (blocks.isNotEmpty) _add(BookQuote(BookQuoteKind.cite, blocks));
  }

  void _image(dom.Element element) {
    final record = _imageAttributes
        .map((name) => int.tryParse(element.attributes[name] ?? ''))
        .nonNulls
        .firstOrNull;
    if (record == null) return;
    _flush();
    imageRecords.add(record);
    _add(BookImage(imageId(record)));
  }

  void _link(dom.Element element, BookStyle style) {
    final id = element.attributes['id'] ?? element.attributes['name'];
    final position = id == null ? null : MobiMarkup.positionOf(id);
    if (position != null) {
      _pendingAnchors.add(id!);
      _lastPosition = position;
    }
    final target = int.tryParse(element.attributes['filepos'] ?? '');
    if (target != null) {
      final label = element.text.trim();
      final anchor = MobiMarkup.anchorOf(target);
      if (_isNoteLabel(label, element, style) &&
          target > _lastPosition &&
          !_contentsAnchors.contains(anchor)) {
        noteAnchors.add(anchor);
        _inlines.add(BookNoteRef(label, anchor));
        return;
      }
    }
    _children(element, style);
  }

  static bool _isNoteLabel(String label, dom.Element link, BookStyle style) =>
      _bracketedLabel.hasMatch(label) ||
      _symbolLabel.hasMatch(label) ||
      (_numberLabel.hasMatch(label) &&
          (style.superscript || link.querySelector('sup') != null));

  void _lineBreak(BookStyle style) {
    final trailing = _inlines.reversed
        .takeWhile((inline) => inline is BookText && inline.text.trim().isEmpty)
        .where((inline) => inline.text == '\n')
        .length;
    if (trailing < _maxLineBreaks) _inlines.add(BookText('\n', style));
  }

  void _text(String data, BookStyle style) {
    var text = data.replaceAll(_spaces, ' ');
    if (text.isEmpty) return;
    final previous = _inlines.lastOrNull;
    if (text.startsWith(' ') &&
        (previous == null ||
            previous.text.endsWith(' ') ||
            previous.text.endsWith('\n'))) {
      text = text.substring(1);
    }
    if (text.isNotEmpty) _inlines.add(BookText(text, style));
  }

  void _flush({int? headingLevel}) {
    final inlines = _trimmed(_inlines);
    _inlines = [];
    if (inlines.isEmpty) return;
    _add(BookParagraph(inlines), headingLevel: headingLevel);
  }

  void _add(BookBlock block, {int? headingLevel}) {
    for (final anchor in _pendingAnchors) {
      anchors[anchor] = entries.length;
      anchorBlocks[anchor] = block;
    }
    _pendingAnchors.clear();
    if (_quotes.isNotEmpty) {
      _quotes.last.add(block);
    } else {
      entries.add(MobiEntry(block, headingLevel: headingLevel));
    }
  }

  static List<BookInline> _trimmed(List<BookInline> inlines) {
    final result = [...inlines];
    while (result.isNotEmpty && result.first is BookText) {
      final first = result.first as BookText;
      final text = first.text.trimLeft();
      if (text.isNotEmpty) {
        result[0] = BookText(text, first.style);
        break;
      }
      result.removeAt(0);
    }
    while (result.isNotEmpty && result.last is BookText) {
      final last = result.last as BookText;
      final text = last.text.trimRight();
      if (text.isNotEmpty) {
        result[result.length - 1] = BookText(text, last.style);
        break;
      }
      result.removeLast();
    }
    return result;
  }
}
