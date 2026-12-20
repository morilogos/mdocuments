import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';

final class DocumentViewerLayout {
  const DocumentViewerLayout._(this.isWide, this.headerWidth);

  factory DocumentViewerLayout.of(Size area) {
    final wide = AppViewport.isShortLandscape(area);
    return DocumentViewerLayout._(
      wide,
      wide
          ? math.min(area.width * _headerShare, _maxHeaderWidth)
          : double.infinity,
    );
  }

  static const _headerShare = 0.62;
  static const _maxHeaderWidth = 560.0;

  final bool isWide;
  final double headerWidth;
}
