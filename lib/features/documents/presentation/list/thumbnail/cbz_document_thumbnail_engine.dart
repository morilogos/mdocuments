import 'package:flutter/widgets.dart';
import 'package:reader_documents/features/documents/data/cbz/cbz_pages.dart';
import 'package:reader_documents/features/documents/data/models/document_file.dart';

import '../../viewer/cbz/cbz_page_image.dart';
import 'document_thumbnail_engine.dart';

final class CbzDocumentThumbnailEngine implements DocumentThumbnailEngine {
  const CbzDocumentThumbnailEngine();

  @override
  Widget build(
    BuildContext context,
    DocumentFile file, {
    bool preview = true,
  }) => _CbzThumbnail(path: file.path);
}

class _CbzThumbnail extends StatefulWidget {
  const _CbzThumbnail({required this.path});

  final String path;

  @override
  State<_CbzThumbnail> createState() => _CbzThumbnailState();
}

class _CbzThumbnailState extends State<_CbzThumbnail> {
  late Future<List<CbzPage>> _pages = CbzPages.list(widget.path);

  @override
  void didUpdateWidget(_CbzThumbnail oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.path != widget.path) _pages = CbzPages.list(widget.path);
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<List<CbzPage>>(
    future: _pages,
    builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) {
        return const SizedBox.shrink();
      }
      final pages = snapshot.data;
      if (pages == null || pages.isEmpty) return const SizedBox.shrink();
      return CbzPageImage(
        archivePath: widget.path,
        page: pages.first,
        thumbnail: true,
      );
    },
  );
}
