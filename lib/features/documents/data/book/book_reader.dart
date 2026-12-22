import 'dart:io';
import 'dart:typed_data';

import '../fb2/fb2_reader.dart';
import '../mobi/mobi_reader.dart';
import '../models/document_file.dart';
import 'book.dart';

abstract interface class BookReader {
  static BookReader of(DocumentType type) => switch (type) {
    DocumentType.fb2 => const Fb2Reader(),
    DocumentType.mobi => const MobiReader(),
    _ => throw UnsupportedError('${type.label} is not a book format'),
  };

  static BookReader forPath(String path) => of(DocumentType.fromPath(path));

  Future<Book> read(String path);

  Future<Uint8List?> readCover(String path);

  Future<String> readExcerpt(String path, int maxChars);

  Future<void> validate(File file);
}
