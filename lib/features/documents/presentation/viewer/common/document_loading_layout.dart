import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/features/documents/data/models/document_file.dart';

enum DocumentLoadingSheet {
  page(AppPageRatio.widthToHeight),
  scan(AppPageRatio.widthToHeight),
  slide(16 / 9),
  text(null);

  const DocumentLoadingSheet(this.aspectRatio);

  factory DocumentLoadingSheet.of(DocumentType? type) => switch (type) {
    DocumentType.djvu => scan,
    DocumentType.powerpoint => slide,
    DocumentType.pdf || DocumentType.docx || DocumentType.cbz || null => page,
    _ => text,
  };

  final double? aspectRatio;

  bool get isPortrait => (aspectRatio ?? 1) < 1;
}

final class DocumentLoadingLayout {
  const DocumentLoadingLayout._(this.sheets, this.focus);

  factory DocumentLoadingLayout.of({
    required DocumentLoadingSheet sheet,
    required Size area,
    required double top,
    required bool paged,
  }) {
    final ratio = sheet.aspectRatio;
    if (ratio == null) return const DocumentLoadingLayout._([], Rect.zero);
    final viewport = Rect.fromLTRB(0, top, area.width, area.height);
    return paged
        ? DocumentLoadingLayout._spread(
            viewport,
            ratio,
            pages: area.width > area.height && sheet.isPortrait ? 2 : 1,
          )
        : DocumentLoadingLayout._stack(viewport, ratio);
  }

  factory DocumentLoadingLayout._spread(
    Rect viewport,
    double ratio, {
    required int pages,
  }) {
    final inner = viewport.deflate(_margin);
    final width = math.max(
      0.0,
      math.min(inner.width / pages, inner.height * ratio),
    );
    final spread = Rect.fromCenter(
      center: viewport.center,
      width: width * pages,
      height: width / ratio,
    );
    return DocumentLoadingLayout._([
      for (var i = 0; i < pages; i++)
        Rect.fromLTWH(
          spread.left + width * i,
          spread.top,
          width,
          spread.height,
        ),
    ], spread);
  }

  factory DocumentLoadingLayout._stack(Rect viewport, double ratio) {
    final width = math.max(
      0.0,
      math.min(viewport.width - _margin * 2, _maxStackWidth),
    );
    final height = width / ratio;
    final left = viewport.center.dx - width / 2;
    final sheets = [
      for (
        var y = viewport.top + _margin;
        height > 0 && y < viewport.bottom;
        y += height + _margin
      )
        Rect.fromLTWH(left, y, width, height),
    ];
    return DocumentLoadingLayout._(sheets, sheets.firstOrNull ?? Rect.zero);
  }

  static const _margin = AppSpacing.sm;
  static const _maxStackWidth = 720.0;

  final List<Rect> sheets;
  final Rect focus;

  bool get isEmpty => sheets.isEmpty;
}
