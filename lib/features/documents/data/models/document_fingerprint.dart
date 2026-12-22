import 'dart:io';

import 'document_file.dart';

final class DocumentFingerprint {
  const DocumentFingerprint({
    required this.path,
    required this.modifiedAt,
    required this.sizeBytes,
  });

  DocumentFingerprint.ofFile(DocumentFile file)
    : this(
        path: file.path,
        modifiedAt: file.modifiedAt,
        sizeBytes: file.sizeBytes,
      );

  static Future<DocumentFingerprint> of(String path) async {
    final stat = await File(path).stat();
    return DocumentFingerprint(
      path: path,
      modifiedAt: stat.modified,
      sizeBytes: stat.size,
    );
  }

  static const _fnvOffset = 0x811c9dc5;
  static const _fnvPrime = 0x01000193;

  final String path;
  final DateTime modifiedAt;
  final int sizeBytes;

  String get hash {
    final key = '$path|${modifiedAt.millisecondsSinceEpoch}|$sizeBytes';
    var hash = _fnvOffset;
    for (final unit in key.codeUnits) {
      hash = ((hash ^ unit) * _fnvPrime) & 0xffffffff;
    }
    return hash.toRadixString(16);
  }
}
