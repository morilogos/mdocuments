import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/features/documents/data/book/book_preview_store.dart';
import 'package:reader_documents/features/documents/data/models/document_file.dart';

import 'document_thumbnail_engine.dart';
import 'text_document_thumbnail_engine.dart';
import 'thumbnail_memory_cache.dart';

final class BookThumbnailEngine implements DocumentThumbnailEngine {
  const BookThumbnailEngine({required this.text});

  final TextDocumentThumbnailEngine text;

  @override
  Widget build(
    BuildContext context,
    DocumentFile file, {
    bool preview = true,
  }) => _BookCover(file: file, fallback: text);
}

final _covers = ThumbnailMemoryCache<Uint8List?>(
  BookPreviewStore.instance.cover,
);

class _BookCover extends StatefulWidget {
  const _BookCover({required this.file, required this.fallback});

  final DocumentFile file;
  final TextDocumentThumbnailEngine fallback;

  @override
  State<_BookCover> createState() => _BookCoverState();
}

class _BookCoverState extends State<_BookCover> {
  late final Future<Uint8List?> _cover = _covers.of(widget.file);

  @override
  Widget build(BuildContext context) => FutureBuilder<Uint8List?>(
    future: _cover,
    builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) {
        return const SizedBox.shrink();
      }
      final cover = snapshot.data;
      if (cover == null) return widget.fallback.build(context, widget.file);
      return ExcludeSemantics(
        child: AppMemoryImage(
          cover,
          fit: BoxFit.cover,
          alignment: Alignment.topCenter,
          errorBuilder: (context, _, _) =>
              widget.fallback.build(context, widget.file),
        ),
      );
    },
  );
}
