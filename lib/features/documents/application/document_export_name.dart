import '../data/models/document_file.dart';
import '../data/models/file_names.dart';

abstract final class DocumentExportName {
  static String of(DocumentFile file, String? title) {
    final clean = title == null ? '' : SafeFileName.clean(title);
    if (clean.isEmpty) return file.name;
    final extension = SafeFileName.extensionOf(file.name);
    return clean.toLowerCase().endsWith(extension.toLowerCase())
        ? clean
        : '$clean$extension';
  }
}
