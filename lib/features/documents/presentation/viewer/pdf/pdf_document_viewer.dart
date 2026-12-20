import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/features/documents/data/models/document_highlight.dart';

import '../common/document_loading_overlay.dart';
import '../common/document_page_spread.dart';
import '../common/page_mark_colors.dart';
import '../contract/document_viewer.dart';
import 'pdf_document_search_session.dart';
import 'pdf_document_text_selection.dart';
import 'pdf_document_viewer_controller.dart';
import 'pdf_rect_mapping.dart';

class PdfDocumentViewer extends DocumentViewer {
  const PdfDocumentViewer({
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

  static const _maxImageBytesCachedOnMemory = 40 * 1024 * 1024;
  static const _pageCacheExtent = 0.5;
  static const _handleHitWidth = 28.0;

  @override
  State<PdfDocumentViewer> createState() => _PdfDocumentViewerState();
}

class _PdfDocumentViewerState extends State<PdfDocumentViewer> {
  final _rawController = PdfViewerController();
  PdfDocumentViewerController? _controller;
  List<PdfViewerPagePaintCallback>? _pagePaintCallbacks;
  Size? _viewport;
  DocumentPageSpread? _spread;

  @override
  void initState() {
    super.initState();
    widget.highlights.addListener(_onHighlightsChanged);
  }

  @override
  void dispose() {
    widget.highlights.removeListener(_onHighlightsChanged);
    _controller?.dispose();
    super.dispose();
  }

  void _onHighlightsChanged() {
    _rebuildPaintCallbacks();
    _rawController.invalidate();
  }

  void _rebuildPaintCallbacks() {
    final searcher = _controller?.search as PdfDocumentSearchSession?;
    setState(() {
      _pagePaintCallbacks = [
        _paintHighlights,
        if (searcher != null) searcher.rawSearcher.pageTextMatchPaintCallback,
      ];
    });
  }

  void _paintHighlights(Canvas canvas, Rect pageRect, PdfPage page) {
    for (final highlight in widget.highlights.value) {
      if (highlight.pageNumber != page.pageNumber) continue;
      final paint = Paint()
        ..color = highlight.color.value.withValues(alpha: 0.5);
      for (final rect in highlight.rects) {
        final screenRect = rect
            .toPdfRect()
            .toRect(page: page, scaledPageSize: pageRect.size)
            .translate(pageRect.left, pageRect.top);
        canvas.drawRect(screenRect, paint);
      }
    }
  }

  Future<void> _onViewerReady(
    PdfDocument document,
    PdfViewerController controller,
  ) async {
    final viewerController = PdfDocumentViewerController(
      controller,
      document,
      pageJump: widget.paged ? _goToPage : null,
      fitPage: widget.paged ? _fitCurrentSlot : null,
    );
    if (widget.paged) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          unawaited(_goToPage(widget.initialPageNumber, Duration.zero));
        }
      });
    }
    _controller = viewerController;
    _rebuildPaintCallbacks();
    widget.onReady(viewerController);

    unawaited(viewerController.loadOutline());

    final searcher = PdfTextSearcher(controller);
    final session = PdfDocumentSearchSession(searcher, controller);
    searcher.addListener(_rebuildPaintCallbacks);
    viewerController.attachSearchSession(session);
  }

  PdfPageLayout _layoutPaged(List<PdfPage> pages, PdfViewerParams params) {
    final spread = DocumentPageSpread.fit(
      pageSizes: [for (final page in pages) Size(page.width, page.height)],
      viewport:
          _viewport ??
          Size(pages.first.width, pages.first.height + params.margin * 2),
    );
    _spread = spread;
    return PdfPageLayout(pageLayouts: spread.pages, documentSize: spread.size);
  }

  bool get _atFit =>
      _rawController.isReady &&
      PageSwipe.atFit(_rawController.currentZoom, _rawController.coverScale);

  int? get _currentSlot {
    final spread = _spread;
    final viewport = _viewport;
    if (spread == null || viewport == null || !_rawController.isReady) {
      return null;
    }
    final zoom = _rawController.currentZoom;
    final left = -_rawController.value.getTranslation().x / zoom;
    return spread.slotAt(left + viewport.width / zoom / 2);
  }

  Future<void> _goToSlot(int index, [Duration duration = PageSwipe.duration]) {
    final spread = _spread;
    if (spread == null || !_rawController.isReady) return Future.value();
    final zoom = _rawController.currentZoom;
    final slot = index.clamp(0, spread.lastSlot);
    final matrix = _rawController.value.clone()
      ..setTranslationRaw(
        -spread.offsetOf(slot) * zoom,
        _rawController.value.getTranslation().y,
        0,
      );
    return _rawController.goTo(matrix, duration: duration);
  }

  void _onViewportChanged(Size viewport) {
    final current = _currentSlot;
    final page = current == null ? null : _spread?.firstPageOf(current);
    _viewport = viewport;
    if (page == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_goToPage(page + 1, Duration.zero));
    });
  }

  Future<void> _fitCurrentSlot() {
    final spread = _spread;
    final slot = _currentSlot;
    if (spread == null || slot == null) return Future.value();
    return _rawController.goTo(
      _rawController.calcMatrixFor(
        spread.centerOf(slot),
        zoom: _rawController.coverScale,
      ),
      duration: PageSwipe.duration,
    );
  }

  Future<void> _goToPage(
    int pageNumber, [
    Duration duration = PageSwipe.duration,
  ]) => _goToSlot(_spread?.slotOf(pageNumber - 1) ?? 0, duration);

  void _snapToPage(ScaleEndDetails details) {
    final spread = _spread;
    if (spread == null || !_atFit) return;
    final index = spread.settle(
      translation: _rawController.value.getTranslation().x,
      zoom: _rawController.currentZoom,
      velocity: details.velocity.pixelsPerSecond.dx,
    );
    unawaited(_goToSlot(index));
  }

  bool _onPagedTap(PdfViewerGeneralTapHandlerDetails details) {
    final viewport = _viewport;
    final current = _currentSlot;
    if (viewport == null || current == null || !_atFit) return false;
    final zone = PageSwipe.zoneAt(details.localPosition.dx, viewport.width);
    if (zone == PageTapZone.middle) return widget.onBackgroundTap();
    unawaited(_goToSlot(current + zone.step));
    return true;
  }

  bool _onGeneralTap(
    BuildContext context,
    PdfViewerController controller,
    PdfViewerGeneralTapHandlerDetails details,
  ) {
    if (details.type == PdfViewerGeneralTapType.doubleTap) {
      unawaited(_controller?.toggleZoomAt(details.localPosition));
      return true;
    }
    if (widget.paged &&
        details.type == PdfViewerGeneralTapType.tap &&
        _onPagedTap(details)) {
      return true;
    }
    if (details.type == PdfViewerGeneralTapType.tap &&
        details.tapOn == PdfViewerPart.background) {
      return widget.onBackgroundTap();
    }
    return false;
  }

  Widget? _buildContextMenu(
    BuildContext context,
    PdfViewerContextMenuBuilderParams params,
  ) => widget.buildContextMenu(
    context,
    PdfDocumentTextSelection(params),
    params.dismissContextMenu,
  );

  Widget? _buildMagnifier(
    BuildContext context,
    PdfTextSelectionAnchor textAnchor,
    PdfViewerSelectionMagnifierParams params,
    Widget magnifierContent,
    Size magnifierContentSize,
    Offset pointerPosition,
    Offset magnifierPosition,
  ) => widget.buildMagnifier(context, magnifierContent, magnifierContentSize);

  double _lineHeightOf(PdfTextSelectionAnchor anchor) =>
      anchor.rect.height * _rawController.currentZoom;

  Widget _buildSelectionHandle(
    BuildContext context,
    PdfTextSelectionAnchor anchor,
    PdfViewerTextSelectionAnchorHandleState state,
  ) => AppSelectionHandle(
    kind: anchor.type == PdfTextSelectionAnchorType.a
        ? AppSelectionHandleKind.start
        : AppSelectionHandleKind.end,
    lineHeight: _lineHeightOf(anchor),
    color: PageMarkColors.handle,
    width: PdfDocumentViewer._handleHitWidth,
  );

  Offset _selectionHandleOffset(
    BuildContext context,
    PdfTextSelectionAnchor anchor,
    PdfViewerTextSelectionAnchorHandleState state,
  ) {
    const half = PdfDocumentViewer._handleHitWidth / 2;
    final lineHeight = _lineHeightOf(anchor);
    return anchor.type == PdfTextSelectionAnchorType.a
        ? Offset(half, lineHeight)
        : Offset(-half, -lineHeight);
  }

  Widget _buildErrorBanner(
    BuildContext context,
    Object error,
    StackTrace? stackTrace,
    PdfDocumentRef documentRef,
  ) => widget.buildErrorBanner(
    context,
    isPasswordProtected: error is PdfPasswordException,
    onBack: () => Navigator.of(context).pop(),
  );

  Widget _buildLoadingBanner(
    BuildContext context,
    int bytesDownloaded,
    int? totalBytes,
  ) => DocumentLoadingOverlay(banner: widget.buildLoadingBanner(context));

  @override
  Widget build(BuildContext context) {
    final palette = context.tokens.palette;

    final viewer = AppTextSelectionTheme(
      color: PageMarkColors.selection,
      child: PdfViewer.file(
        widget.file.path,
        initialPageNumber: widget.initialPageNumber,
        controller: _rawController,
        passwordProvider: widget.passwordProvider,
        params: PdfViewerParams(
          backgroundColor: palette.paper,
          layoutPages: widget.paged ? _layoutPaged : null,
          interactionEndFrictionCoefficient: PageSwipe.friction(
            paged: widget.paged,
          ),
          onInteractionEnd: widget.paged ? _snapToPage : null,
          maxImageBytesCachedOnMemory:
              PdfDocumentViewer._maxImageBytesCachedOnMemory,
          horizontalCacheExtent: PdfDocumentViewer._pageCacheExtent,
          verticalCacheExtent: PdfDocumentViewer._pageCacheExtent,
          sizeDelegateProvider: const PdfViewerSizeDelegateProviderLegacy(
            useAlternativeFitScaleAsMinScale: false,
          ),
          behaviorControlParams: const PdfViewerBehaviorControlParams(
            loadPageDimensionsOnDemand: true,
          ),
          loadingBannerBuilder: _buildLoadingBanner,
          errorBannerBuilder: _buildErrorBanner,
          onGeneralTap: _onGeneralTap,
          onPageChanged: widget.onPageChanged,
          onViewerReady: _onViewerReady,
          buildContextMenu: _buildContextMenu,
          pagePaintCallbacks: _pagePaintCallbacks,
          matchTextColor: PageMarkColors.searchMatch,
          activeMatchTextColor: PageMarkColors.activeSearchMatch,
          textSelectionParams: PdfTextSelectionParams(
            buildSelectionHandle: _buildSelectionHandle,
            calcSelectionHandleOffset: _selectionHandleOffset,
            magnifier: PdfViewerSelectionMagnifierParams(
              builder: _buildMagnifier,
            ),
          ),
        ),
      ),
    );
    if (!widget.paged) return viewer;
    return LayoutBuilder(
      builder: (context, constraints) {
        final viewport = constraints.biggest;
        if (viewport != _viewport) _onViewportChanged(viewport);
        return viewer;
      },
    );
  }
}
