import 'package:flutter/widgets.dart';
import 'package:reader_documents/features/documents/data/models/document_file.dart';

import '../../viewer/audio/audio_cover.dart';
import 'document_thumbnail_engine.dart';

final class AudioThumbnailEngine implements DocumentThumbnailEngine {
  const AudioThumbnailEngine();

  @override
  Widget build(
    BuildContext context,
    DocumentFile file, {
    bool preview = true,
  }) => AudioCover(file: file);
}
