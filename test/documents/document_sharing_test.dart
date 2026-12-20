import 'package:flutter_test/flutter_test.dart';
import 'package:reader_documents/features/documents/data/models/document_file.dart';
import 'package:reader_documents/features/documents/presentation/actions/document_sharing.dart';

void main() {
  test('DjVu is shared as a document file, not as an image', () {
    expect(DocumentType.djvu.shareMimeType, isNot(startsWith('image/')));
    expect(DocumentType.djvu.shareMimeType, 'application/x-djvu');
  });
}
