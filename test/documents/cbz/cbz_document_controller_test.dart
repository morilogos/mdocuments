import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reader_documents/features/documents/data/archive/zip_contents.dart';
import 'package:reader_documents/features/documents/data/cbz/cbz_pages.dart';
import 'package:reader_documents/features/documents/presentation/viewer/cbz/cbz_document_controller.dart';

void main() {
  testWidgets('page navigation tracks jumps with one-based page numbers', (
    tester,
  ) async {
    final pages = [
      for (var index = 0; index < 3; index++)
        CbzPage(
          ZipEntryInfo(
            index: index,
            path: '$index.png',
            size: 1,
            readable: true,
          ),
        ),
    ];
    final controller = CbzDocumentController(
      path: 'comic.cbz',
      pages: pages,
      initialPage: 2,
    );
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: PageView.builder(
          controller: controller.pageView,
          itemCount: pages.length,
          onPageChanged: controller.onPageChanged,
          itemBuilder: (_, index) => Text('Page ${index + 1}'),
        ),
      ),
    );

    expect(controller.pageNavigation, same(controller));
    expect(controller.pageCount, 3);
    expect(controller.currentPage, 2);
    await controller.goToPage(3);
    await tester.pump();
    expect(controller.currentPage, 3);
    await controller.goToPage(0);
    await tester.pump();
    expect(controller.currentPage, 1);
  });
}
