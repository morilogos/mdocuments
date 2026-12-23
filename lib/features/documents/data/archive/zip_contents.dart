import 'dart:io';
import 'dart:isolate';

import 'package:archive/archive_io.dart';
import 'package:path/path.dart' as p;

enum ZipReadFailure implements Exception { damaged, protected, empty }

class ZipEntryInfo {
  const ZipEntryInfo({
    required this.index,
    required this.path,
    required this.size,
    required this.readable,
  });

  final int index;
  final String path;
  final int size;
  final bool readable;

  String get name => p.posix.basename(path);
}

class ZipExtraction {
  const ZipExtraction({required this.files, required this.failed});

  final List<String> files;
  final int failed;
}

abstract final class ZipContents {
  static const _readableMethods = {0, 8, 12};

  static Future<List<ZipEntryInfo>> list(String archivePath) =>
      Isolate.run(() => _list(archivePath));

  static Future<ZipExtraction> extract(
    String archivePath,
    Map<int, String> namesByIndex,
    String targetDir,
  ) => Isolate.run(() => _extract(archivePath, namesByIndex, targetDir));

  static List<ZipEntryInfo> _list(String archivePath) {
    final input = InputFileStream(archivePath);
    try {
      final headers = _read(input);
      if (headers.any((header) => header.generalPurposeBitFlag & 1 != 0)) {
        throw ZipReadFailure.protected;
      }
      final entries = [
        for (final (index, header) in headers.indexed)
          if (!_isDirectory(header.filename))
            ZipEntryInfo(
              index: index,
              path: header.filename.replaceAll('\\', '/'),
              size: header.uncompressedSize,
              readable: _readableMethods.contains(header.compressionMethod),
            ),
      ];
      if (entries.isEmpty) throw ZipReadFailure.empty;
      return entries;
    } finally {
      input.closeSync();
    }
  }

  static ZipExtraction _extract(
    String archivePath,
    Map<int, String> namesByIndex,
    String targetDir,
  ) {
    final input = InputFileStream(archivePath);
    final files = <String>[];
    var failed = 0;
    try {
      final headers = _read(input);
      for (final MapEntry(key: index, value: name) in namesByIndex.entries) {
        final target = p.join(targetDir, name);
        final output = OutputFileStream(target);
        try {
          headers[index].file!.decompress(output);
          output.closeSync();
          if (_crcOf(target) != headers[index].crc32) {
            throw const FormatException('crc');
          }
          files.add(target);
        } on FileSystemException {
          output.closeSync();
          rethrow;
        } catch (_) {
          output.closeSync();
          File(target).deleteSync();
          failed++;
        }
      }
    } finally {
      input.closeSync();
    }
    return ZipExtraction(files: files, failed: failed);
  }

  static int _crcOf(String path) {
    final file = File(path).openSync();
    try {
      var crc = 0;
      for (
        var chunk = file.readSync(_chunk);
        chunk.isNotEmpty;
        chunk = file.readSync(_chunk)
      ) {
        crc = getCrc32(chunk, crc);
      }
      return crc;
    } finally {
      file.closeSync();
    }
  }

  static const _chunk = 1 << 20;

  static bool _signed(InputFileStream input) {
    if (input.length < 4) return false;
    final head = input.peekBytes(2).toUint8List();
    return head[0] == 0x50 && head[1] == 0x4B;
  }

  static List<ZipFileHeader> _read(InputFileStream input) {
    if (!_signed(input)) throw ZipReadFailure.damaged;
    try {
      return (ZipDirectory()..read(input)).fileHeaders;
    } on ZipReadFailure {
      rethrow;
    } catch (_) {
      throw ZipReadFailure.damaged;
    }
  }

  static bool _isDirectory(String name) =>
      name.endsWith('/') || name.endsWith('\\');
}
