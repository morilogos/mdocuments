import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import '../book/book.dart';
import '../book/book_reader.dart';
import 'fb2_parser.dart';
import 'fb2_text_decoder.dart';

final class UnreadableFb2Document implements Exception {
  const UnreadableFb2Document();
}

final class Fb2Reader implements BookReader {
  const Fb2Reader();

  static final _coverRef = RegExp(
    r'''<coverpage>\s*<[^>]*image[^>]*href\s*=\s*["']#?([^"']+)["']''',
  );
  static const _binaryOpen = '<binary';
  static const _binaryClose = '</binary>';
  static final _spaces = RegExp(r'\s+');

  @override
  Future<Book> read(String path) => Isolate.run(() => _parse(path));

  @override
  Future<Uint8List?> readCover(String path) => Isolate.run(() => _cover(path));

  @override
  Future<String> readExcerpt(String path, int maxChars) =>
      Isolate.run(() => _parse(path).excerpt(maxChars));

  @override
  Future<void> validate(File file) async {
    try {
      await read(file.path);
    } on Exception {
      throw const UnreadableFb2Document();
    }
  }

  static Book _parse(String path) =>
      Fb2Parser.parse(Fb2TextDecoder.decode(File(path).readAsBytesSync()));

  static Uint8List? _cover(String path) {
    final String xml;
    try {
      xml = latin1.decode(
        Fb2TextDecoder.xmlBytes(File(path).readAsBytesSync()),
        allowInvalid: true,
      );
    } on Exception {
      return null;
    }
    final binaries = xml.indexOf(_binaryOpen);
    final head = binaries < 0 ? xml : xml.substring(0, binaries);
    final id = _coverRef.firstMatch(head)?.group(1);
    if (id == null || binaries < 0) return null;
    final data = _binary(xml, binaries, id);
    if (data == null) return null;
    try {
      return base64.decode(data.replaceAll(_spaces, ''));
    } on FormatException {
      return null;
    }
  }

  static String? _binary(String xml, int from, String id) {
    final idAttribute = RegExp('\\bid\\s*=\\s*["\']${RegExp.escape(id)}["\']');
    var start = xml.indexOf(_binaryOpen, from);
    while (start >= 0) {
      final tagEnd = xml.indexOf('>', start);
      if (tagEnd < 0) return null;
      final tag = xml.substring(start, tagEnd);
      if (idAttribute.hasMatch(tag)) {
        final end = xml.indexOf(_binaryClose, tagEnd);
        return end < 0 ? null : xml.substring(tagEnd + 1, end);
      }
      start = xml.indexOf(_binaryOpen, tagEnd);
    }
    return null;
  }
}
