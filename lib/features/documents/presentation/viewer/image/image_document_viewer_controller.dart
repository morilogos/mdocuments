import 'package:flutter/widgets.dart';

import '../common/document_zoom_toggle.dart';
import '../contract/document_viewer_controller.dart';

class ImageDocumentViewerController extends DocumentViewerController
    implements DocumentZoomControls {
  ImageDocumentViewerController() {
    transform.addListener(notifyListeners);
  }

  final transform = TransformationController();
  Size _viewport = Size.zero;

  @override
  DocumentZoomControls get zoomControls => this;

  @override
  double get zoom => transform.value.getMaxScaleOnAxis();

  @override
  double get minZoom => 1;

  @override
  double get maxZoom => 5;

  void updateViewport(Size viewport) {
    if (_viewport == viewport) return;
    _viewport = viewport;
    transform.value = Matrix4.identity();
  }

  @override
  Future<void> setZoom(double value) async => _setZoomAt(
    _viewport.center(Offset.zero),
    value.clamp(minZoom, maxZoom).toDouble(),
  );

  @override
  Future<void> toggleZoomAt(Offset focus) async => _setZoomAt(
    focus,
    DocumentZoomToggle.next(zoom: zoom, fit: minZoom, max: maxZoom),
  );

  void _setZoomAt(Offset focus, double target) {
    if (target == minZoom) {
      transform.value = Matrix4.identity();
      return;
    }
    final translation = transform.value.getTranslation();
    final imagePoint = (focus - Offset(translation.x, translation.y)) / zoom;
    final moved = focus - imagePoint * target;
    transform.value = Matrix4.identity()
      ..translateByDouble(moved.dx, moved.dy, 0, 1)
      ..scaleByDouble(target, target, 1, 1);
  }

  @override
  void dispose() {
    transform
      ..removeListener(notifyListeners)
      ..dispose();
    super.dispose();
  }
}
