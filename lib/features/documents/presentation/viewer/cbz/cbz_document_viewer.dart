import 'package:flutter/widgets.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/features/documents/data/cbz/cbz_pages.dart';

import '../contract/document_viewer.dart';
import 'cbz_document_controller.dart';
import 'cbz_page_image.dart';

class CbzDocumentViewer extends DocumentViewer {
  const CbzDocumentViewer({
    required super.file,
    required super.initialPageNumber,
    required super.highlights,
    required super.onPageChanged,
    required super.onReady,
    required super.onBackgroundTap,
    required super.passwordProvider,
    required super.buildContextMenu,
    required super.buildMagnifier,
    required super.buildErrorBanner,
    required super.buildLoadingBanner,
    super.paged,
    super.key,
  });

  @override
  State<CbzDocumentViewer> createState() => _CbzDocumentViewerState();
}

class _CbzDocumentViewerState extends State<CbzDocumentViewer> {
  late Future<List<CbzPage>> _pages = CbzPages.list(widget.file.path);
  CbzDocumentController? _controller;

  @override
  void didUpdateWidget(CbzDocumentViewer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.file.path == widget.file.path) return;
    _controller?.dispose();
    _controller = null;
    _pages = CbzPages.list(widget.file.path);
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  void _ready(List<CbzPage> pages) {
    if (_controller != null) return;
    final page = widget.initialPageNumber.clamp(1, pages.length);
    final path = widget.file.path;
    final controller = CbzDocumentController(
      path: path,
      pages: pages,
      initialPage: page,
    );
    _controller = controller;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _controller != controller || widget.file.path != path) {
        return;
      }
      widget.onReady(controller);
      widget.onPageChanged(page);
    });
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<List<CbzPage>>(
    future: _pages,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return widget.buildErrorBanner(
          context,
          isPasswordProtected: false,
          onBack: () => Navigator.of(context).pop(),
        );
      }
      if (snapshot.connectionState != ConnectionState.done) {
        return widget.buildLoadingBanner(context);
      }
      final pages = snapshot.data!;
      _ready(pages);
      return ColoredBox(
        color: context.tokens.palette.paper,
        child: PageView.builder(
          controller: _controller!.pageView,
          scrollDirection: widget.paged ? Axis.horizontal : Axis.vertical,
          itemCount: pages.length,
          onPageChanged: (index) {
            _controller!.onPageChanged(index);
            widget.onPageChanged(index + 1);
          },
          itemBuilder: (context, index) => GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: widget.onBackgroundTap,
            child: Center(
              child: CbzPageImage(
                key: ValueKey(index),
                archivePath: widget.file.path,
                page: pages[index],
              ),
            ),
          ),
        ),
      );
    },
  );
}
