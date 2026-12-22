import 'package:flutter/material.dart';
import 'package:reader_documents/features/documents/data/models/document_file.dart';

import '../contract/document_viewer.dart';
import '../contract/document_viewer_controller.dart';
import 'fb2_document.dart';
import 'fb2_note_sheet.dart';
import 'fb2_scroll_view.dart';
import 'paged/fb2_paged_view.dart';

class Fb2DocumentViewer extends StatefulWidget {
  const Fb2DocumentViewer({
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
  State<Fb2DocumentViewer> createState() => _Fb2DocumentViewerState();
}

class _Fb2DocumentViewerState extends State<Fb2DocumentViewer> {
  late final Future<Fb2Document> _document = Fb2Document.read(widget.file.path);

  @override
  Widget build(BuildContext context) => FutureBuilder<Fb2Document>(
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

  Widget _book(BuildContext context, Fb2Document document) {
    void openNote(String label, String noteId) => Fb2NoteSheet.open(
      context,
      book: document.book,
      label: label,
      noteId: noteId,
    );

    return widget.paged
        ? Fb2PagedView(
            document: document,
            initialReadingFraction: widget.initialReadingFraction,
            onReadingFractionChanged: widget.onReadingFractionChanged,
            onReady: widget.onReady,
            onBackgroundTap: widget.onBackgroundTap,
            onOpenNote: openNote,
            buildContextMenu: widget.buildContextMenu,
          )
        : Fb2ScrollView(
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
