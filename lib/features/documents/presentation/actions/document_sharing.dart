import 'package:path/path.dart' as p;
import 'package:reader_documents/features/documents/data/models/document_file.dart';
import 'package:share_plus/share_plus.dart';

abstract final class DocumentSharing {
  static Future<void> share(DocumentFile file) => shareMany([file]);

  static Future<void> shareMany(List<DocumentFile> files) =>
      SharePlus.instance.share(
        ShareParams(
          files: [
            for (final file in files)
              XFile(file.path, mimeType: file.shareMimeType),
          ],
        ),
      );
}

extension DocumentShareMimeType on DocumentFile {
  String? get shareMimeType => switch (type) {
    DocumentType.markdown => 'text/markdown',
    DocumentType.djvu => 'application/x-djvu',
    DocumentType.image => switch (p.extension(name).toLowerCase()) {
      '.png' => 'image/png',
      '.jpg' || '.jpeg' => 'image/jpeg',
      '.webp' => 'image/webp',
      _ => null,
    },
    _ => null,
  };
}
