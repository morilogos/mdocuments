import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'fb2_book.dart';
import 'fb2_parser.dart';
import 'fb2_text_decoder.dart';

final class UnreadableFb2Document implements Exception {
  const UnreadableFb2Document();
}

abstract final class Fb2Reader {
  static final _coverRef = RegExp(
    r'<coverpage>\s*<[^>]*image[^>]*href\s*=\s*"#?([^"]+)"',
  );
  static final _spaces = RegExp(r'\s+');

  static Future<Fb2Book> read(String path) => Isolate.run(() => _parse(path));

  static Future<Uint8List?> readCover(String path) =>
      Isolate.run(() => _cover(path));

  static Future<String> readExcerpt(String path, int maxChars) =>
      Isolate.run(() => _parse(path).excerpt(maxChars));

  static Future<void> validate(File file) async {
    try {
      await read(file.path);
    } on Exception {
      throw const UnreadableFb2Document();
    }
  }

  static Fb2Book _parse(String path) =>
      Fb2Parser.parse(Fb2TextDecoder.decode(File(path).readAsBytesSync()));

  static Uint8List? _cover(String path) {
    final String text;
    try {
      text = Fb2TextDecoder.decode(File(path).readAsBytesSync());
    } on Exception {
      return null;
    }
    final id = _coverRef.firstMatch(text)?.group(1);
    if (id == null) return null;
    final data = RegExp(
      '<binary[^>]*id\\s*=\\s*"${RegExp.escape(id)}"[^>]*>([^<]+)</binary>',
    ).firstMatch(text)?.group(1);
    if (data == null) return null;
    try {
      return base64.decode(data.replaceAll(_spaces, ''));
    } on FormatException {
      return null;
    }
  }
}
