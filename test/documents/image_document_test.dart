import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:reader_documents/features/documents/data/document_import_validator.dart';
import 'package:reader_documents/features/documents/data/image/image_import_validator.dart';
import 'package:reader_documents/features/documents/data/models/document_file.dart';

void main() {
  test('image extensions are recognized without changing SVG source files', () {
    for (final name in ['photo.PNG', 'photo.JPG', 'photo.JPEG', 'photo.WEBP']) {
      expect(DocumentType.fromPath(name), DocumentType.image);
    }
    expect(DocumentType.fromPath('drawing.svg'), DocumentType.sourceCode);
  });

  group('image import', () {
    late Directory directory;

    setUp(() async => directory = await Directory.systemTemp.createTemp());
    tearDown(() async => directory.delete(recursive: true));

    Future<File> file(String name, List<int> bytes) async =>
        File('${directory.path}/$name')..writeAsBytesSync(bytes);

    test('accepts PNG, JPEG, and WebP signatures', () async {
      final samples = {
        'a.png': [137, 80, 78, 71, 13, 10, 26, 10, 0, 0, 0, 0],
        'b.jpeg': [0xff, 0xd8, 0xff, 0xe0],
        'c.webp': [82, 73, 70, 70, 0, 0, 0, 0, 87, 69, 66, 80],
      };
      for (final entry in samples.entries) {
        final image = await file(entry.key, entry.value);
        await DocumentImportValidator.validate(DocumentType.image, image);
      }
    });

    test('rejects a renamed non-image and a truncated file', () async {
      for (final (name, bytes) in [
        ('text.jpg', 'not an image'.codeUnits),
        ('empty.png', <int>[137, 80, 78]),
      ]) {
        final image = await file(name, bytes);
        await expectLater(
          DocumentImportValidator.validate(DocumentType.image, image),
          throwsA(isA<UnreadableImageDocument>()),
        );
      }
    });
  });
}
