import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:reader_documents/features/documents/data/audio/audio_preview_store.dart';
import 'package:reader_documents/features/documents/data/djvu/djvu_document.dart';
import 'package:reader_documents/features/documents/data/djvu/djvu_workers.dart';
import 'package:reader_documents/features/documents/data/book/book_preview_store.dart';
import 'package:reader_documents/features/documents/data/models/document_fingerprint.dart';
import 'package:reader_documents/features/documents/data/models/document_file.dart';
import 'package:reader_documents/features/documents/presentation/list/thumbnail/pdf_document_thumbnail_engine.dart';
import 'package:reader_documents/features/documents/presentation/viewer/djvu/djvu_page_image.dart';

final class ContinueReadingCover {
  const ContinueReadingCover();

  static const _width = 320;
  static const _folder = 'continue_reading_widget';

  Future<String?> render(DocumentFile file) async {
    try {
      final folder = Directory(
        p.join((await getApplicationSupportDirectory()).path, _folder),
      );
      final target = File(p.join(folder.path, _nameOf(file)));
      if (await target.exists()) return target.path;

      final bytes = await _bytesOf(file);
      if (bytes == null) return null;
      if (await folder.exists()) await folder.delete(recursive: true);
      await folder.create(recursive: true);
      await target.writeAsBytes(bytes, flush: true);
      return target.path;
    } catch (_) {
      return null;
    }
  }

  String _nameOf(DocumentFile file) =>
      'cover_${DocumentFingerprint.ofFile(file).hash}';

  Future<Uint8List?> _bytesOf(DocumentFile file) => switch (file.type) {
    DocumentType.pdf => _pdf(file.path),
    DocumentType.djvu => _djvu(file.path),
    DocumentType.fb2 || DocumentType.mobi => _book(file.path),
    DocumentType.audio => AudioPreviewStore.instance.cover(file.path),
    _ => Future.value(),
  };

  Future<Uint8List?> _pdf(String path) async {
    final image = await PdfDocumentThumbnailEngine.renderFirstPage(
      path,
      _width,
    );
    return image == null ? null : await _png(image);
  }

  Future<Uint8List?> _djvu(String path) async {
    final document = await DjvuDocument.open(
      await DjvuWorkers.thumbnails,
      path,
    );
    try {
      final raster = await document.renderPage(0, _width).result;
      if (raster == null) return null;
      return await _png(await djvuRasterToImage(raster));
    } finally {
      document.close();
    }
  }

  Future<Uint8List?> _book(String path) async {
    final cover = await BookPreviewStore.instance.cover(path);
    if (cover == null) return null;
    final codec = await ui.instantiateImageCodec(cover, targetWidth: _width);
    try {
      return await _png((await codec.getNextFrame()).image);
    } finally {
      codec.dispose();
    }
  }

  Future<Uint8List?> _png(ui.Image image) async {
    try {
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      return data?.buffer.asUint8List();
    } finally {
      image.dispose();
    }
  }
}
