import 'dart:io';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reader_documents/features/documents/data/cbz/cbz_pages.dart';
import 'package:reader_documents/features/documents/data/document_import_validator.dart';
import 'package:reader_documents/features/documents/data/models/document_file.dart';

void main() {
  late Directory directory;

  setUp(
    () async => directory = await Directory.systemTemp.createTemp('cbz_test_'),
  );
  tearDown(() async => directory.delete(recursive: true));

  File archive(Map<String, List<int>> files) {
    final contents = Archive();
    for (final entry in files.entries) {
      contents.addFile(ArchiveFile.bytes(entry.key, entry.value));
    }
    return File('${directory.path}/comic.cbz')
      ..writeAsBytesSync(ZipEncoder().encodeBytes(contents));
  }

  test('recognizes CBZ and sorts readable pages naturally', () async {
    expect(DocumentType.fromPath('Comic.CBZ'), DocumentType.cbz);
    expect(
      DocumentType.cbz.mimeTypeForPath('Comic.cbz'),
      'application/vnd.comicbook+zip',
    );
    final file = archive({
      'chapter/10.jpg': [10],
      'chapter/2.png': [2],
      'chapter/1.webp': [1],
      'chapter/notes.txt': [3],
      '__MACOSX/0.png': [4],
      '.hidden/0.png': [5],
    });

    await DocumentImportValidator.validate(DocumentType.cbz, file);
    final pages = await CbzPages.list(file.path);
    expect(pages.map((page) => page.name), ['1.webp', '2.png', '10.jpg']);
    expect(await CbzPages.read(file.path, pages[1]), [2]);
  });

  test(
    'rejects an archive without image pages and a damaged archive',
    () async {
      final noPages = archive({
        'README.txt': [1, 2, 3],
      });
      await expectLater(CbzPages.list(noPages.path), throwsA(isA<Exception>()));

      final damaged = File('${directory.path}/damaged.cbz')
        ..writeAsBytesSync([1, 2, 3]);
      await expectLater(
        DocumentImportValidator.validate(DocumentType.cbz, damaged),
        throwsA(isA<Exception>()),
      );
    },
  );
}
