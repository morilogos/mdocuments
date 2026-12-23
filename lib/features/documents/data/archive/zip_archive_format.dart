import 'package:path/path.dart' as p;

import '../models/document_file.dart';

abstract final class ZipArchiveFormat {
  static const extension = 'zip';

  static const mimeTypes = ['application/zip', 'application/x-zip-compressed'];

  static bool matches(String path) =>
      p.extension(path).toLowerCase() == '.$extension' &&
      DocumentType.fromPath(path) == DocumentType.other;
}

abstract final class ImportableFormats {
  static final mimeTypes = List<String>.unmodifiable({
    ...DocumentType.supportedMimeTypes,
    ...ZipArchiveFormat.mimeTypes,
  });

  static final sharedMimeTypes = List<String>.unmodifiable({
    ...DocumentType.sharedMimeTypes,
    ...ZipArchiveFormat.mimeTypes,
  });

  static final extensions = List<String>.unmodifiable({
    ...DocumentType.supportedExtensions,
    ZipArchiveFormat.extension,
  });

  static bool accepts(String path) =>
      DocumentType.fromPath(path).isSupported || ZipArchiveFormat.matches(path);
}
