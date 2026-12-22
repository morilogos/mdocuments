import 'package:flutter/widgets.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';

import '../../image/image_document_source.dart';
import '../common/document_loading_overlay.dart';
import '../contract/document_viewer.dart';
import 'image_document_viewer_controller.dart';

class ImageDocumentViewer extends DocumentViewer {
  const ImageDocumentViewer({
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
    super.key,
  });

  @override
  State<ImageDocumentViewer> createState() => _ImageDocumentViewerState();
}

class _ImageDocumentViewerState extends State<ImageDocumentViewer> {
  late final _controller = ImageDocumentViewerController();
  Size? _viewport;
  bool _readyReported = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _scheduleViewport(Size viewport) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _viewport != viewport) return;
      _controller.updateViewport(viewport);
      if (!_readyReported) {
        _readyReported = true;
        widget.onReady(_controller);
      }
    });
  }

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: context.tokens.palette.paper,
    child: LayoutBuilder(
      builder: (context, constraints) {
        final viewport = constraints.biggest;
        if (viewport != _viewport) {
          _viewport = viewport;
          _scheduleViewport(viewport);
        }
        final image = Image(
          image: ImageDocumentSource.viewer(
            widget.file.path,
            context.tokens.graphics,
          ),
          width: viewport.width,
          height: viewport.height,
          fit: BoxFit.contain,
          semanticLabel: widget.file.name,
          frameBuilder: (context, child, frame, _) => frame == null
              ? DocumentLoadingOverlay(
                  banner: widget.buildLoadingBanner(context),
                )
              : child,
          errorBuilder: (context, error, stack) => widget.buildErrorBanner(
            context,
            isPasswordProtected: false,
            onBack: () => Navigator.of(context).pop(),
          ),
        );
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onBackgroundTap,
          child: InteractiveViewer(
            transformationController: _controller.transform,
            minScale: _controller.minZoom,
            maxScale: _controller.maxZoom,
            child: SizedBox.fromSize(size: viewport, child: image),
          ),
        );
      },
    ),
  );
}
