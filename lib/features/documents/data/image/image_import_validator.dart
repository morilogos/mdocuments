import 'dart:io';

import 'package:path/path.dart' as p;

final class UnreadableImageDocument implements Exception {
  const UnreadableImageDocument();
}

abstract final class ImageImportValidator {
  static const _png = [137, 80, 78, 71, 13, 10, 26, 10];

  /// Checks the file signature without decoding a potentially huge image.
  /// The viewer handles damaged pixel data with its normal error UI.
  static Future<void> validate(File file) async {
    final reader = await file.open();
    try {
      final header = await reader.read(12);
      final extension = p.extension(file.path).toLowerCase();
      final valid = switch (extension) {
        '.png' => _startsWith(header, _png),
        '.jpg' || '.jpeg' => _startsWith(header, [0xff, 0xd8, 0xff]),
        '.webp' =>
          _startsWith(header, 'RIFF'.codeUnits) &&
              header.length >= 12 &&
              _startsWith(header.skip(8).toList(), 'WEBP'.codeUnits),
        _ => false,
      };
      if (!valid) throw const UnreadableImageDocument();
    } finally {
      await reader.close();
    }
  }

  static bool _startsWith(List<int> bytes, List<int> prefix) {
    if (bytes.length < prefix.length) return false;
    for (var index = 0; index < prefix.length; index++) {
      if (bytes[index] != prefix[index]) return false;
    }
    return true;
  }
}
