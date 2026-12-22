import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:html/parser.dart' as parser;

import 'mobi_encoding.dart';

final class MobiContentsEntry {
  const MobiContentsEntry({required this.anchor, required this.title});

  final String anchor;
  final String title;
}

final class MobiMarkup {
  const MobiMarkup._(this.html, this.contents);

  factory MobiMarkup.of(Uint8List text, MobiEncoding encoding) {
    final raw = latin1.decode(text);
    final contents = _contents(raw, encoding);
    final anchored = encoding.decode(latin1.encode(_anchored(raw)));
    return MobiMarkup._(
      anchored.replaceAll(_guide, '').replaceAll(_mbpTag, ''),
      contents,
    );
  }

  static const _anchorPrefix = 'filepos';
  static const _contentsLimit = 256 * 1024;
  static final _filepos = RegExp(
    r'''\bfilepos\s*=\s*["']?(\d+)''',
    caseSensitive: false,
  );
  static final _contentsReference = RegExp(
    r'''<reference\b[^>]*\btype\s*=\s*["']?toc\b[^>]*>''',
    caseSensitive: false,
  );
  static final _link = RegExp(
    r'''<a\b[^>]*\bfilepos\s*=\s*["']?(\d+)[^>]*>(.*?)</a\s*>''',
    caseSensitive: false,
    dotAll: true,
  );
  static final _pageBreak = RegExp('<mbp:pagebreak', caseSensitive: false);
  static final _guide = RegExp(
    r'<guide\b.*?</guide\s*>',
    caseSensitive: false,
    dotAll: true,
  );
  static final _mbpTag = RegExp(r'</?mbp:[^>]*>', caseSensitive: false);
  static final _spaces = RegExp(r'\s+');

  final String html;
  final List<MobiContentsEntry> contents;

  static String anchorOf(int position) => '$_anchorPrefix$position';

  static int? positionOf(String anchor) => anchor.startsWith(_anchorPrefix)
      ? int.tryParse(anchor.substring(_anchorPrefix.length))
      : null;

  static List<MobiContentsEntry> _contents(String raw, MobiEncoding encoding) {
    final reference = _contentsReference.firstMatch(raw)?.group(0);
    final start = int.tryParse(
      _filepos.firstMatch(reference ?? '')?.group(1) ?? '',
    );
    if (start == null || start >= raw.length) return const [];
    final pageEnd = _pageBreak.allMatches(raw, start + 1).firstOrNull?.start;
    final end = math.min(pageEnd ?? raw.length, start + _contentsLimit);
    return [
      for (final link in _link.allMatches(
        raw.substring(start, math.min(end, raw.length)),
      ))
        if (_plain(link.group(2)!, encoding) case final title
            when title.isNotEmpty)
          MobiContentsEntry(
            anchor: anchorOf(int.parse(link.group(1)!)),
            title: title,
          ),
    ];
  }

  static String _plain(String fragment, MobiEncoding encoding) => parser
      .parseFragment(encoding.decode(latin1.encode(fragment)))
      .text!
      .replaceAll(_spaces, ' ')
      .trim();

  static String _anchored(String raw) {
    final positions = {
      for (final match in _filepos.allMatches(raw)) int.parse(match.group(1)!),
    }.where((position) => position < raw.length).toList()..sort();
    final out = StringBuffer();
    var copied = 0;
    for (final position in positions) {
      var at = position;
      if (raw.codeUnitAt(position) != 0x3C) {
        final close = raw.indexOf('>', position);
        final open = raw.indexOf('<', position);
        if (close >= 0 && (open < 0 || close < open)) at = close + 1;
      }
      at = math.max(at, copied);
      out
        ..write(raw.substring(copied, at))
        ..write('<a id="${anchorOf(position)}"></a>');
      copied = at;
    }
    out.write(raw.substring(copied));
    return out.toString();
  }
}
