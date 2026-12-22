import 'package:flutter/widgets.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/features/documents/data/models/document_file.dart';

import '../../image/image_document_source.dart';
import 'document_thumbnail_engine.dart';

final class ImageDocumentThumbnailEngine implements DocumentThumbnailEngine {
  const ImageDocumentThumbnailEngine();

  @override
  Widget build(BuildContext context, DocumentFile file, {bool preview = true}) {
    return Image(
      image: ImageDocumentSource.thumbnail(
        file.path,
        context.tokens.graphics,
        preview: preview,
      ),
      fit: BoxFit.cover,
      width: double.infinity,
      height: double.infinity,
      errorBuilder: (_, _, _) => const SizedBox.shrink(),
    );
  }
}
