import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../preview_cache.dart';
import 'book_reader.dart';

final class BookPreviewStore {
  const BookPreviewStore({
    this.directory = _defaultDirectory,
    this.readerOf = BookReader.forPath,
  });

  static const instance = BookPreviewStore();

  static Future<String> readExcerpt(String path, int maxChars) =>
      instance.excerpt(path, maxChars);

  static const _folder = 'book_previews';

  final Future<Directory> Function() directory;
  final BookReader Function(String path) readerOf;

  static Future<Directory> _defaultDirectory() async =>
      Directory(p.join((await getTemporaryDirectory()).path, _folder));

  Future<Uint8List?> cover(String path) async {
    final bytes = await _cached(
      path,
      'cover',
      () async => await readerOf(path).readCover(path) ?? Uint8List(0),
    );
    return bytes.isEmpty ? null : bytes;
  }

  Future<String> excerpt(String path, int maxChars) async => utf8.decode(
    await _cached(
      path,
      'excerpt$maxChars',
      () async => utf8.encode(await readerOf(path).readExcerpt(path, maxChars)),
    ),
  );

  Future<Uint8List> _cached(
    String path,
    String kind,
    Future<Uint8List> Function() read,
  ) => PreviewCache(directory).read(path, kind, read);
}
