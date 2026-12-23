import 'package:flutter_test/flutter_test.dart';
import 'package:reader_documents/features/documents/application/document_export_name.dart';
import 'package:reader_documents/features/documents/data/models/document_file.dart';
import 'package:reader_documents/features/documents/data/models/file_names.dart';

void main() {
  DocumentFile file(String name) => DocumentFile(
    path: '/docs/$name',
    name: name,
    type: DocumentType.fromPath(name),
    sizeBytes: 1,
    modifiedAt: DateTime(2026),
  );

  test('exported files carry the title shown in the app', () {
    expect(DocumentExportName.of(file('scan_0042.pdf'), null), 'scan_0042.pdf');
    expect(DocumentExportName.of(file('scan_0042.pdf'), '  '), 'scan_0042.pdf');
    expect(
      DocumentExportName.of(file('scan_0042.pdf'), 'Война и мир'),
      'Война и мир.pdf',
    );
    expect(
      DocumentExportName.of(file('scan_0042.pdf'), 'Отчёт.PDF'),
      'Отчёт.PDF',
    );
    expect(
      DocumentExportName.of(file('a.pdf'), 'Том 1: часть/2?'),
      'Том 1 часть 2.pdf',
    );
    expect(
      DocumentExportName.of(file('book.fb2.zip'), 'Острова'),
      'Острова.fb2.zip',
    );
  });

  test('repeated names get a number before the whole extension', () {
    final names = UniqueFileNames();

    expect(names.claim('Книга.pdf'), 'Книга.pdf');
    expect(names.claim('книга.PDF'), 'книга (2).PDF');
    expect(names.claim('Острова.fb2.zip'), 'Острова.fb2.zip');
    expect(names.claim('Острова.fb2.zip'), 'Острова (2).fb2.zip');
  });
}
