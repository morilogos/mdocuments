import 'dart:io';

import 'doc/doc_text.dart';
import 'cbz/cbz_pages.dart';
import 'fb2/fb2_reader.dart';
import 'image/image_import_validator.dart';
import 'mobi/mobi_reader.dart';
import 'models/document_file.dart';
import 'utf8_document_text.dart';

typedef ValidateDocumentImport = Future<void> Function(
  DocumentType type,
  File stagedCopy,
);

/// Defines the optional content check for each format. The repository gives
/// it a staged copy so it checks the same bytes that will enter the library.
abstract final class DocumentImportValidator {
  static Future<void> validate(DocumentType type, File stagedCopy) async {
    final validator = switch (type) {
      DocumentType.sourceCode ||
      DocumentType.plainText => validateUtf8DocumentText,
      DocumentType.doc => validateDocDocument,
      DocumentType.fb2 => const Fb2Reader().validate,
      DocumentType.mobi => const MobiReader().validate,
      DocumentType.image => ImageImportValidator.validate,
      DocumentType.cbz => (file) async => CbzPages.list(file.path),
      DocumentType.pdf ||
      DocumentType.docx ||
      DocumentType.powerpoint ||
      DocumentType.djvu ||
      DocumentType.markdown ||
      DocumentType.video ||
      DocumentType.audio ||
      DocumentType.other => null,
    };
    await validator?.call(stagedCopy);
  }
}
