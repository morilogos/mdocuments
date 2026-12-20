import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/features/documents/data/djvu/djvu_document.dart';
import 'package:reader_documents/features/documents/data/djvu/djvu_worker.dart';
import 'package:reader_documents/features/documents/data/models/document_page_text.dart';
import 'package:reader_documents/features/documents/data/djvu/djvu_workers.dart';

import '../common/document_loading_overlay.dart';
import '../common/document_page_spread.dart';
import '../contract/document_viewer.dart';
import '../common/page_text_selection.dart';
import 'djvu_document_viewer_controller.dart';
import 'djvu_page_image.dart';
import 'djvu_page_layout.dart';
import 'djvu_page_marks.dart';
import 'djvu_selection_overlay.dart';
import 'djvu_tiles.dart';

/// Shows a DjVu document as a vertical strip of pages, each decoded natively
/// when it nears the screen. A long press selects text on one page.
class DjvuDocumentViewer extends DocumentViewer {
  const DjvuDocumentViewer({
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
  State<DjvuDocumentViewer> createState() => _DjvuDocumentViewerState();
}

class _DjvuDocumentViewerState extends State<DjvuDocumentViewer>
    with SingleTickerProviderStateMixin {
  /// Pages this many viewport heights above and below the screen are
  /// decoded ahead of time.
  static const _cacheExtent = 0.75;

  /// Tiles this share of the viewport beyond the screen are decoded ahead,
  /// so a short pan shows sharp text at once.
  static const _tileExtent = 0.25;

  /// Whole-page render widths snap to this step, so a small resize reuses
  /// an image.
  static const _renderWidthStep = 128;

  /// Upper bound on one whole-page image, about 32 MB of RGBA.
  static const _maxRenderPixels = 8 * 1024 * 1024;

  late final _slide =
      AnimationController(vsync: this, duration: PageSwipe.duration)
        ..addListener(_onSlide)
        ..addStatusListener(_onSlideStatus);
  Matrix4Tween? _slideTween;

  DjvuDocument? _document;
  DjvuDocumentViewerController? _controller;
  Object? _error;
  DjvuPageLayout? _layout;
  Size? _viewport;
  var _readyReported = false;
  var _gestureActive = false;

  final _selection = PageTextSelectionController();

  /// The page a long press started on, while its finger is down.
  DocumentPageText? _pressedPage;
  var _pressing = false;

  /// The zoom tiles are decoded for; it follows the live zoom only when a
  /// gesture ends, so a pinch does not queue tiles per frame.
  var _renderZoom = 1.0;

  @override
  void initState() {
    super.initState();
    unawaited(_open());
  }

  Future<void> _open() async {
    try {
      final worker = await DjvuWorkers.viewer;
      final document = await DjvuDocument.open(worker, widget.file.path);
      if (!mounted) {
        document.close();
        return;
      }
      setState(() {
        _document = document;
        _controller = DjvuDocumentViewerController(
          document: document,
          onPageChanged: widget.onPageChanged,
          animateTo: _animateTo,
        )..addListener(_onControllerChanged);
      });
    } catch (error, stack) {
      // An unreadable file is the reader's problem and gets the error
      // banner only; a failing decoder is a bug worth logging.
      final badFile = error is DjvuOpenException && error.cause == null;
      if (!badFile) {
        FlutterError.reportError(
          FlutterErrorDetails(
            exception: error,
            stack: stack,
            library: 'djvu viewer',
            context: ErrorDescription('while opening ${widget.file.path}'),
          ),
        );
      }
      if (mounted) setState(() => _error = error);
    }
  }

  @override
  void dispose() {
    _controller
      ?..removeListener(_onControllerChanged)
      ..dispose();
    _document?.close();
    _selection.dispose();
    _slide.dispose();
    super.dispose();
  }

  void _onControllerChanged() {
    // Page and zoom changes from the toolbar arrive without a gesture.
    if (!_gestureActive && !_slide.isAnimating) _syncRenderZoom();
  }

  void _syncRenderZoom() {
    final zoom = _controller?.zoom ?? 1;
    if (zoom != _renderZoom) setState(() => _renderZoom = zoom);
  }

  void _onInteractionStart(ScaleStartDetails details) {
    _gestureActive = true;
    _slide.stop();
  }

  void _onInteractionEnd(ScaleEndDetails details) {
    _gestureActive = false;
    _syncRenderZoom();
    if (widget.paged) _snapToPage(details.velocity.pixelsPerSecond.dx);
  }

  bool get _atFit {
    final controller = _controller;
    return controller != null &&
        PageSwipe.atFit(controller.zoom, controller.minZoom);
  }

  void _snapToPage(double velocity) {
    final controller = _controller;
    final spread = _layout?.spread;
    if (controller == null || spread == null || !_atFit) return;
    _slideTo(
      spread.settle(
        translation: controller.transform.value.getTranslation().x,
        zoom: controller.zoom,
        velocity: velocity,
      ),
    );
  }

  void _slideTo(int index) => _animateTo(_controller!.slotMatrix(index));

  void _animateTo(Matrix4 target) {
    _slideTween = Matrix4Tween(
      begin: _controller!.transform.value.clone(),
      end: target,
    );
    _slide.forward(from: 0);
  }

  void _onSlideStatus(AnimationStatus status) {
    if (status.isCompleted && mounted) _syncRenderZoom();
  }

  void _onSlide() {
    final tween = _slideTween;
    if (tween == null) return;
    _controller?.transform.value = tween.transform(
      Curves.easeOutCubic.transform(_slide.value),
    );
  }

  /// Applies a new viewport after this frame: moving the transform during
  /// build would notify the screen while it is building.
  void _scheduleGeometry(DjvuPageLayout layout, Size viewport) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final controller = _controller;
      if (!mounted || controller == null || _layout != layout) return;
      controller.updateGeometry(layout, viewport);
      if (!_readyReported) {
        _readyReported = true;
        unawaited(controller.goToPage(widget.initialPageNumber));
        widget.onReady(controller);
      }
    });
  }

  /// The whole page is decoded for zoom 1; deeper zoom adds tiles over it.
  int _renderWidth(int index, double pageWidth) {
    final (sourceWidth, sourceHeight) = _document!.pageSizes[index];
    final wanted = pageWidth * MediaQuery.devicePixelRatioOf(context);
    final snapped = ((wanted / _renderWidthStep).ceil() * _renderWidthStep)
        .toDouble();
    final pixelCap = math.sqrt(_maxRenderPixels * sourceWidth / sourceHeight);
    return math
        .min(snapped, math.min(pixelCap, sourceWidth.toDouble()))
        .round()
        .clamp(1, 1 << 15);
  }

  @override
  Widget build(BuildContext context) {
    if (_error != null) {
      return widget.buildErrorBanner(
        context,
        isPasswordProtected: false,
        onBack: () => Navigator.of(context).pop(),
      );
    }
    final document = _document;
    final controller = _controller;
    if (document == null || controller == null) {
      return DocumentLoadingOverlay(banner: widget.buildLoadingBanner(context));
    }

    return ColoredBox(
      color: context.tokens.palette.paper,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final viewport = constraints.biggest;
          final pages = _fitsLayout(viewport)
              ? _layout!
              : _layout = _computeLayout(document, viewport);
          if (viewport != _viewport) {
            _viewport = viewport;
            _scheduleGeometry(pages, viewport);
          }

          final viewer = GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapUp: (details) => _onTap(details.localPosition),
            onLongPressStart: _onLongPressStart,
            onLongPressMoveUpdate: _onLongPressMove,
            onLongPressEnd: (_) => _endPress(),
            onLongPressCancel: _endPress,
            child: InteractiveViewer(
              transformationController: controller.transform,
              constrained: false,
              minScale: controller.minZoom,
              maxScale: controller.maxZoom,
              boundaryMargin: EdgeInsets.zero,
              interactionEndFrictionCoefficient: PageSwipe.friction(
                paged: widget.paged,
              ),
              onInteractionStart: _onInteractionStart,
              onInteractionEnd: _onInteractionEnd,
              child: SizedBox.fromSize(
                size: pages.size,
                child: ListenableBuilder(
                  listenable: controller.transform,
                  builder: (context, _) => _buildPages(pages, controller),
                ),
              ),
            ),
          );
          return Stack(
            children: [
              Positioned.fill(child: viewer),
              Positioned.fill(
                child: DjvuSelectionOverlay(
                  controller: controller,
                  selection: _selection,
                  showMenu: !_pressing,
                  buildMenu: (context, selection) => widget.buildContextMenu(
                    context,
                    selection,
                    _selection.clear,
                  ),
                  onDragEdge: _dragEdge,
                  onDragEnd: () {},
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  bool _fitsLayout(Size viewport) => switch ((widget.paged, _layout)) {
    (_, null) => false,
    (true, final layout?) => layout.spread?.slot == viewport,
    (false, final layout?) =>
      layout.spread == null && layout.size.width == viewport.width,
  };

  DjvuPageLayout _computeLayout(DjvuDocument document, Size viewport) =>
      widget.paged
      ? DjvuPageLayout.paged(pageSizes: document.pageSizes, viewport: viewport)
      : DjvuPageLayout.compute(
          pageSizes: document.pageSizes,
          viewportWidth: viewport.width,
        );

  void _onTap(Offset position) {
    if (_selection.value != null) {
      _selection.clear();
      return;
    }
    final current = _controller?.currentSlot;
    final viewport = _viewport;
    final zone = viewport == null
        ? PageTapZone.middle
        : PageSwipe.zoneAt(position.dx, viewport.width);
    if (widget.paged && current != null && _atFit && zone.step != 0) {
      _slideTo(current + zone.step);
    } else {
      widget.onBackgroundTap();
    }
  }

  Future<void> _onLongPressStart(LongPressStartDetails details) async {
    final controller = _controller!;
    final point = controller.toDocument(details.localPosition);
    final pageNumber = controller.pageAt(point);
    if (pageNumber == null) return;
    setState(() => _pressing = true);
    final text = await _document!.pageText(pageNumber);
    if (!mounted) return;
    final (x, y) = controller.toPage(pageNumber, point);
    final reach = _document!.pageSizes[pageNumber - 1].$1 * 0.01;
    final word = text.wordAt(x, y, reach: reach);
    if (word == null) {
      _selection.clear();
      return;
    }
    _pressedPage = _pressing ? text : null;
    _selection.selectWord(text, word);
    unawaited(HapticFeedback.selectionClick());
  }

  void _onLongPressMove(LongPressMoveUpdateDetails details) {
    final page = _pressedPage;
    final offset = page == null ? null : _offsetAt(page, details.localPosition);
    if (offset != null) _selection.extendTo(offset);
  }

  void _endPress() {
    _pressedPage = null;
    if (_pressing) setState(() => _pressing = false);
  }

  SelectionEdge _dragEdge(SelectionEdge edge, Offset point) {
    final selected = _selection.value;
    final offset = selected == null ? null : _offsetAt(selected.page, point);
    return offset == null ? edge : _selection.moveEdge(edge, offset);
  }

  /// The caret offset in [page] nearest to [viewportPoint].
  int? _offsetAt(DocumentPageText page, Offset viewportPoint) {
    final controller = _controller!;
    final (x, y) = controller.toPage(
      page.pageNumber,
      controller.toDocument(viewportPoint),
    );
    return page.offsetAt(x, y);
  }

  Widget _buildPages(
    DjvuPageLayout layout,
    DjvuDocumentViewerController controller,
  ) {
    final visible = controller.layout == null
        ? Rect.fromLTWH(0, 0, layout.size.width, layout.size.width * 2)
        : controller.visibleRect;
    final range = layout.pagesNear(visible, _cacheExtent);
    final tileArea = visible.inflate(visible.shortestSide * _tileExtent);
    final pixelRatio = MediaQuery.devicePixelRatioOf(context);
    return Stack(
      children: [
        if (range != null)
          for (var index = range.first; index <= range.last; index++)
            Positioned.fromRect(
              key: ValueKey(index),
              rect: layout.pages[index],
              child: Stack(
                fit: StackFit.expand,
                children: [
                  DjvuPageImage(
                    document: _document!,
                    pageIndex: index,
                    renderWidth: _renderWidth(index, layout.pages[index].width),
                  ),
                  ..._buildTiles(
                    index,
                    layout.pages[index],
                    tileArea,
                    pixelRatio,
                  ),
                  DjvuPageMarks(
                    pageNumber: index + 1,
                    sourceSize: _document!.pageSizes[index],
                    highlights: widget.highlights,
                    selection: _selection,
                    search: controller.search,
                  ),
                ],
              ),
            ),
      ],
    );
  }

  Iterable<Widget> _buildTiles(
    int index,
    Rect page,
    Rect area,
    double pixelRatio,
  ) {
    final sourceSize = _document!.pageSizes[index];
    final width = djvuTileRenderWidth(
      zoom: _renderZoom,
      screenWidth: page.width * pixelRatio,
      sourceWidth: sourceSize.$1,
    );
    if (width == null) return const [];
    return [
      for (final slot in djvuVisibleTiles(
        page: page,
        visible: area,
        renderWidth: width,
        sourceSize: sourceSize,
      ))
        Positioned.fromRect(
          key: ValueKey((width, slot.tile.col, slot.tile.row)),
          rect: slot.rect,
          child: DjvuPageImage(
            document: _document!,
            pageIndex: index,
            renderWidth: width,
            tile: slot.tile,
          ),
        ),
    ];
  }
}
