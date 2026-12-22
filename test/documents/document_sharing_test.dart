import 'package:flutter_test/flutter_test.dart';
import 'package:reader_documents/features/documents/data/models/document_file.dart';
import 'package:reader_documents/features/documents/presentation/actions/document_sharing.dart';

void main() {
  test('DjVu is shared as a document file, not as an image', () {
    final file = DocumentFile(
      path: '/books/book.djvu',
      name: 'book.djvu',
      type: DocumentType.djvu,
      sizeBytes: 0,
      modifiedAt: DateTime(2026),
    );
    expect(file.shareMimeType, isNot(startsWith('image/')));
    expect(file.shareMimeType, 'application/x-djvu');
  });

  test('images are shared with the MIME type of their extension', () {
    for (final (name, mime) in [
      ('photo.PNG', 'image/png'),
      ('photo.jpg', 'image/jpeg'),
      ('photo.jpeg', 'image/jpeg'),
      ('photo.webp', 'image/webp'),
    ]) {
      final file = DocumentFile(
        path: '/images/$name',
        name: name,
        type: DocumentType.image,
        sizeBytes: 0,
        modifiedAt: DateTime(2026),
      );
      expect(file.shareMimeType, mime);
    }
  });
}
