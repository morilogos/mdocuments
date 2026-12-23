import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:reader_documents/features/documents/application/archive/archive_export.dart';
import 'package:reader_documents/features/documents/application/archive/archive_import.dart';
import 'package:reader_documents/features/documents/application/archive/archive_notes.dart';
import 'package:reader_documents/features/documents/data/archive/zip_contents.dart';
import 'package:reader_documents/features/documents/data/archive/zip_packer.dart';
import 'package:reader_documents/features/documents/data/models/document_bookmark.dart';
import 'package:reader_documents/features/documents/data/models/document_file.dart';
import 'package:reader_documents/features/documents/data/models/document_highlight.dart';

void main() {
  late Directory root;

  setUp(() async => root = await Directory.systemTemp.createTemp('zip-test-'));
  tearDown(() => root.delete(recursive: true));

  DocumentFile document(String folder, String name, List<int> bytes) {
    final file = File(p.join(root.path, folder, name))
      ..createSync(recursive: true)
      ..writeAsBytesSync(bytes);
    return DocumentFile(
      path: file.path,
      name: name,
      type: DocumentType.fromPath(name),
      sizeBytes: bytes.length,
      modifiedAt: DateTime(2026, 12, 23),
    );
  }

  ArchiveExport exporter({
    List<DocumentHighlight> highlights = const [],
    List<DocumentBookmark> bookmarks = const [],
  }) => ArchiveExport(
    packer: const ZipPacker(),
    notes: ArchiveNotesSource(
      highlights: (_) async => highlights,
      bookmarks: (_) async => bookmarks,
      titleOf: (file) => file.name,
    ),
    nameOf: (file) => file.name,
    workDirectory: () async => Directory(p.join(root.path, 'out')),
  );

  final labels = ArchiveNotesLabels(
    fileName: 'Notes.md',
    title: 'Notes',
    quotes: 'Quotes',
    bookmarks: 'Bookmarks',
    note: 'Note',
    page: (page) => 'Page $page',
  );

  String zipWith(Map<String, List<int>> files, {String? password}) {
    final path = p.join(root.path, 'source-${files.length}.zip');
    final encoder = ZipEncoder(password: password);
    final archive = Archive();
    for (final MapEntry(:key, :value) in files.entries) {
      archive.add(ArchiveFile.bytes(key, value));
    }
    File(path).writeAsBytesSync(encoder.encodeBytes(archive));
    return path;
  }

  test('packs documents with unique names and a notes file', () async {
    final pdf = document('a', 'book.pdf', List.filled(4000, 65));
    final twin = document('b', 'book.pdf', [1, 2, 3]);
    final photo = document('a', 'photo.jpg', [9, 8, 7]);
    final export = exporter(
      highlights: [
        DocumentHighlight(
          id: 'h',
          pageNumber: 12,
          startIndex: 0,
          endIndex: 4,
          rects: const [],
          color: DocumentHighlightColor.yellow,
          text: 'Quoted line',
          createdAt: DateTime(2026),
          note: 'check this',
        ),
      ],
    );

    final job = await export.start(
      ArchiveRequest(
        files: [pdf, twin, photo],
        fileName: 'pack.zip',
        notes: ArchiveNotesDigest(labels),
      ),
    );
    final archive = await job.result;

    final entries = await ZipContents.list(archive.path);
    expect(entries.map((entry) => entry.path), [
      'book.pdf',
      'book (2).pdf',
      'photo.jpg',
      'Notes.md',
    ]);
    final input = InputFileStream(archive.path);
    final headers = (ZipDirectory()..read(input)).fileHeaders;
    expect(headers[0].compressionMethod, 8);
    expect(headers[2].compressionMethod, 0);
    final notes = String.fromCharCodes(
      headers[3].file!.getStream().toUint8List(),
    );
    input.closeSync();
    expect(notes, contains('> Quoted line'));
    expect(notes, contains('Note: check this'));

    final out = await Directory(p.join(root.path, 'x')).create();
    final extraction = await ZipContents.extract(archive.path, {
      1: 'twin.pdf',
    }, out.path);
    expect(File(extraction.files.single).readAsBytesSync(), [1, 2, 3]);
  });

  test('a cancelled pack leaves no archive behind', () async {
    final big = document('a', 'big.txt', List.filled(8 << 20, 66));
    final job = await exporter().start(
      ArchiveRequest(files: [big, big, big], fileName: 'big.zip'),
    );

    await job.cancel();

    await expectLater(job.result, throwsA(isA<ZipPackCancelled>()));
    expect(File(job.outputPath).existsSync(), isFalse);
  });

  test('protected and damaged archives are reported', () async {
    final locked = zipWith({'a.pdf': List.filled(50, 1)}, password: 'secret');
    final broken = p.join(root.path, 'broken.zip');
    File(broken).writeAsStringSync('not a zip at all');

    await expectLater(
      ZipContents.list(locked),
      throwsA(ZipReadFailure.protected),
    );
    await expectLater(
      ZipContents.list(broken),
      throwsA(ZipReadFailure.damaged),
    );
  });

  test('a corrupted entry is skipped instead of extracted', () async {
    final archive = Archive()
      ..add(
        ArchiveFile.bytes('good.txt', 'intact text'.codeUnits)
          ..compression = CompressionType.none,
      )
      ..add(
        ArchiveFile.bytes('bad.txt', 'original text'.codeUnits)
          ..compression = CompressionType.none,
      );
    final bytes = ZipEncoder().encodeBytes(archive);
    final at = String.fromCharCodes(bytes).indexOf('original text');
    bytes[at] ^= 0x20;
    final path = p.join(root.path, 'corrupt.zip');
    File(path).writeAsBytesSync(bytes);
    final out = await Directory(p.join(root.path, 'out')).create();

    final extraction = await ZipContents.extract(path, {
      0: 'good.txt',
      1: 'bad.txt',
    }, out.path);

    expect(extraction.files.map(p.basename), ['good.txt']);
    expect(extraction.failed, 1);
    expect(File(p.join(out.path, 'bad.txt')).existsSync(), isFalse);
  });

  test('imports the chosen documents and skips the rest', () async {
    final path = zipWith({
      'slides/lecture.pdf': [1],
      'notes/lecture.pdf': [2],
      'setup.exe': [3],
      '__MACOSX/._lecture.pdf': [4],
      'inner.zip': [5],
      'book.fb2.zip': [6],
    });
    final imported = <String>[];
    final importer = ArchiveImport(
      importFile: (source) async {
        imported.add(p.basename(source));
        return DocumentFile(
          path: source,
          name: p.basename(source),
          type: DocumentType.fromPath(source),
          sizeBytes: 1,
          modifiedAt: DateTime(2026),
        );
      },
      workDirectory: () async => Directory(p.join(root.path, 'import')),
      discardSource: (_) async {},
    );

    final preview = await importer.preview(path);
    final kinds = {
      for (final entry in preview.entries) entry.info.path: entry.kind,
    };
    expect(kinds, {
      'book.fb2.zip': ArchiveEntryKind.document,
      'notes/lecture.pdf': ArchiveEntryKind.document,
      'slides/lecture.pdf': ArchiveEntryKind.document,
      'setup.exe': ArchiveEntryKind.unsupported,
      '__MACOSX/._lecture.pdf': ArchiveEntryKind.service,
      'inner.zip': ArchiveEntryKind.nestedArchive,
    });

    final pdfs = {
      for (final entry in preview.importable)
        if (entry.info.path.endsWith('.pdf')) entry.info.index,
    };
    final result = await importer.run(preview, pdfs);

    expect(imported, unorderedEquals(['lecture.pdf', 'lecture (2).pdf']));
    expect(result.added, hasLength(2));
    expect(result.skipped, 4);
  });
}
