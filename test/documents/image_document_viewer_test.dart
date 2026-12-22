import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reader_documents/features/documents/data/models/document_file.dart';
import 'package:reader_documents/features/documents/data/models/document_highlight.dart';
import 'package:reader_documents/features/documents/presentation/viewer/contract/document_viewer_controller.dart';
import 'package:reader_documents/features/documents/presentation/viewer/image/image_document_viewer.dart';

import '../helpers/test_app.dart';

void main() {
  testWidgets('opens an image with zoom and without page or text controls', (
    tester,
  ) async {
    DocumentViewerController? controller;
    await pumpTestApp(
      tester,
      ImageDocumentViewer(
        file: DocumentFile(
          path: 'assets/pdf.png',
          name: 'sample.png',
          type: DocumentType.image,
          sizeBytes: 0,
          modifiedAt: DateTime(2026),
        ),
        initialPageNumber: 1,
        highlights: ValueNotifier(const <DocumentHighlight>[]),
        onPageChanged: (_) {},
        onReady: (ready) => controller = ready,
        onBackgroundTap: () => true,
        passwordProvider: () async => null,
        buildContextMenu: (_, _, _) => null,
        buildMagnifier: (_, content, _) => content,
        buildErrorBanner: (
          _, {
          required isPasswordProtected,
          required onBack,
        }) => const Text('image error'),
        buildLoadingBanner: (_) => const Text('loading'),
      ),
    );
    await tester.pump();

    expect(controller, isNotNull);
    expect(controller!.pageNavigation, isNull);
    expect(controller!.search, isNull);
    expect(find.byType(InteractiveViewer), findsOneWidget);

    await controller!.zoomControls!.setZoom(2);
    await tester.pump();
    expect(controller!.zoomControls!.zoom, 2);
    await controller!.zoomControls!.toggleZoomAt(const Offset(100, 100));
    expect(controller!.zoomControls!.zoom, 1);
  });
}
