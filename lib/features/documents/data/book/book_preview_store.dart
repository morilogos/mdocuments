import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../models/document_fingerprint.dart';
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
  ) async {
    final entry = await _entryOf(path, kind);
    if (entry == null) return read();
    if (await entry.exists()) return entry.readAsBytes();

    final bytes = await read();
    await _write(entry, bytes);
    return bytes;
  }

  Future<File?> _entryOf(String path, String kind) async {
    try {
      final fingerprint = await DocumentFingerprint.of(path);
      return File(
        p.join((await directory()).path, '${fingerprint.hash}.$kind'),
      );
    } on Object {
      return null;
    }
  }

  Future<void> _write(File file, Uint8List bytes) async {
    try {
      await file.parent.create(recursive: true);
      final partial = File('${file.path}.part');
      await partial.writeAsBytes(bytes, flush: true);
      await partial.rename(file.path);
    } on Object {
      return;
    }
  }
}
