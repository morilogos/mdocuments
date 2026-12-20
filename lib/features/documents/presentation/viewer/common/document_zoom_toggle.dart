import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../contract/document_viewer_controller.dart';
import 'document_page_spread.dart';

abstract final class DocumentZoomToggle {
  static const factor = 2.5;

  static double next({
    required double zoom,
    required double fit,
    required double max,
  }) => PageSwipe.atFit(zoom, fit) ? math.min(fit * factor, max) : fit;
}

class DocumentDoubleTapZoom extends StatefulWidget {
  const DocumentDoubleTapZoom({
    required this.zoom,
    required this.child,
    super.key,
  });

  final DocumentZoomControls? zoom;
  final Widget child;

  @override
  State<DocumentDoubleTapZoom> createState() => _DocumentDoubleTapZoomState();
}

class _DocumentDoubleTapZoomState extends State<DocumentDoubleTapZoom> {
  Offset? _focus;

  void _onDoubleTap() {
    final focus = _focus;
    final zoom = widget.zoom;
    if (focus == null || zoom == null) return;
    unawaited(zoom.toggleZoomAt(focus));
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.zoom != null;
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onDoubleTapDown: enabled
          ? (details) => _focus = details.localPosition
          : null,
      onDoubleTap: enabled ? _onDoubleTap : null,
      child: widget.child,
    );
  }
}
