import 'package:flutter/material.dart';
import 'package:reader_documents/features/documents/data/book/book_reader.dart';
import 'package:reader_documents/features/documents/data/models/document_file.dart';

import '../contract/document_viewer.dart';
import '../contract/document_viewer_controller.dart';
import 'book_document.dart';
import 'book_note_sheet.dart';
import 'book_scroll_view.dart';
import 'paged/book_paged_view.dart';

class BookDocumentViewer extends StatefulWidget {
  const BookDocumentViewer({
    required this.file,
    required this.initialReadingFraction,
    required this.onReadingFractionChanged,
    required this.onReady,
    required this.onBackgroundTap,
    required this.buildContextMenu,
    required this.buildErrorBanner,
    required this.buildLoadingBanner,
    this.paged = false,
    super.key,
  });

  final DocumentFile file;
  final double initialReadingFraction;
  final ValueChanged<double> onReadingFractionChanged;
  final ValueChanged<DocumentViewerController> onReady;
  final DocumentBackgroundTapHandler onBackgroundTap;
  final DocumentContextMenuBuilder buildContextMenu;
  final DocumentErrorBannerBuilder buildErrorBanner;
  final DocumentLoadingBannerBuilder buildLoadingBanner;
  final bool paged;

  @override
  State<BookDocumentViewer> createState() => _BookDocumentViewerState();
}

class _BookDocumentViewerState extends State<BookDocumentViewer> {
  late final Future<BookDocument> _document = BookDocument.read(
    BookReader.of(widget.file.type),
    widget.file.path,
  );

  @override
  Widget build(BuildContext context) => FutureBuilder<BookDocument>(
    future: _document,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return widget.buildErrorBanner(
          context,
          isPasswordProtected: false,
          onBack: () => Navigator.of(context).maybePop(),
        );
      }
      final document = snapshot.data;
      if (document == null) return widget.buildLoadingBanner(context);
      return _book(context, document);
    },
  );

  Widget _book(BuildContext context, BookDocument document) {
    void openNote(String label, String noteId) => BookNoteSheet.open(
      context,
      book: document.book,
      label: label,
      noteId: noteId,
    );

    return widget.paged
        ? BookPagedView(
            document: document,
            initialReadingFraction: widget.initialReadingFraction,
            onReadingFractionChanged: widget.onReadingFractionChanged,
            onReady: widget.onReady,
            onBackgroundTap: widget.onBackgroundTap,
            onOpenNote: openNote,
            buildContextMenu: widget.buildContextMenu,
          )
        : BookScrollView(
            document: document,
            initialReadingFraction: widget.initialReadingFraction,
            onReadingFractionChanged: widget.onReadingFractionChanged,
            onReady: widget.onReady,
            onBackgroundTap: widget.onBackgroundTap,
            onOpenNote: openNote,
            buildContextMenu: widget.buildContextMenu,
          );
  }
}
