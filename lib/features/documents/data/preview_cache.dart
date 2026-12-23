import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'models/document_fingerprint.dart';

final class PreviewCache {
  const PreviewCache(this.directory);

  factory PreviewCache.temporary(String folder) => PreviewCache(
    () async => Directory(p.join((await getTemporaryDirectory()).path, folder)),
  );

  final Future<Directory> Function() directory;

  Future<Uint8List> read(
    String path,
    String kind,
    Future<Uint8List> Function() load,
  ) async {
    final entry = await _entryOf(path, kind);
    if (entry == null) return load();
    if (await entry.exists()) return entry.readAsBytes();

    final bytes = await load();
    await _write(entry, bytes);
    return bytes;
  }

  Future<void> write(String path, String kind, Uint8List bytes) async {
    final entry = await _entryOf(path, kind);
    if (entry != null) await _write(entry, bytes);
  }

  Future<File?> fileOf(String path, String kind) async {
    final entry = await _entryOf(path, kind);
    return entry != null && await entry.exists() ? entry : null;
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
