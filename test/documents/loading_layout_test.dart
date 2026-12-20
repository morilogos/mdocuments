import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reader_documents/features/documents/data/models/document_file.dart';
import 'package:reader_documents/features/documents/presentation/viewer/common/document_loading_layout.dart';

void main() {
  DocumentLoadingLayout layout(
    DocumentType type,
    Size area, {
    required bool paged,
  }) => DocumentLoadingLayout.of(
    sheet: DocumentLoadingSheet.of(type),
    area: area,
    top: paged ? 0 : 80,
    paged: paged,
  );

  test('paged mode centres one page in portrait and a spread in landscape', () {
    final portrait = layout(
      DocumentType.pdf,
      const Size(400, 800),
      paged: true,
    );
    final landscape = layout(
      DocumentType.pdf,
      const Size(800, 400),
      paged: true,
    );

    expect(portrait.sheets, hasLength(1));
    expect(portrait.sheets.single.center.dy, closeTo(400, 0.5));
    expect(landscape.sheets, hasLength(2));
    expect(landscape.focus.center.dx, closeTo(400, 0.5));
    expect(
      landscape.sheets.first.left + landscape.sheets.last.right,
      closeTo(800, 0.5),
    );
  });

  test('scroll mode stacks page-shaped sheets below the header', () {
    final scroll = layout(
      DocumentType.docx,
      const Size(400, 800),
      paged: false,
    );

    expect(scroll.sheets.length, greaterThan(1));
    expect(scroll.sheets.first.top, greaterThanOrEqualTo(80));
    expect(
      scroll.sheets.first.width / scroll.sheets.first.height,
      closeTo(1 / 1.414, 0.01),
    );
  });

  test('slides are wide and text formats draw no sheet', () {
    final slides = layout(
      DocumentType.powerpoint,
      const Size(400, 800),
      paged: false,
    );

    expect(slides.sheets.first.width, greaterThan(slides.sheets.first.height));
    expect(
      layout(DocumentType.fb2, const Size(400, 800), paged: false).sheets,
      isEmpty,
    );
  });
}
