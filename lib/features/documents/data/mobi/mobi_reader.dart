import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import '../book/book.dart';
import '../book/book_reader.dart';
import 'mobi_book.dart';
import 'mobi_problem.dart';

final class MobiReader implements BookReader {
  const MobiReader();

  @override
  Future<Book> read(String path) => Isolate.run(() => _read(path));

  @override
  Future<Uint8List?> readCover(String path) => Isolate.run(() {
    try {
      return MobiBook.cover(File(path).readAsBytesSync());
    } on Exception {
      return null;
    }
  });

  @override
  Future<String> readExcerpt(String path, int maxChars) =>
      Isolate.run(() => _read(path).excerpt(maxChars));

  @override
  Future<void> validate(File file) => read(file.path);

  static Book _read(String path) {
    try {
      return MobiBook.read(File(path).readAsBytesSync());
    } on UnreadableMobiDocument {
      rethrow;
    } on Object {
      throw const UnreadableMobiDocument(MobiProblem.damaged);
    }
  }
}
