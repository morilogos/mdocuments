import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reader_documents/features/documents/presentation/viewer/common/document_zoom_toggle.dart';
import 'package:reader_documents/features/documents/presentation/viewer/contract/document_viewer_controller.dart';

class _Zoom implements DocumentZoomControls {
  final focuses = <Offset>[];

  @override
  double zoom = 1;

  @override
  double get minZoom => 1;

  @override
  double get maxZoom => 5;

  @override
  Future<void> setZoom(double zoom) async => this.zoom = zoom;

  @override
  Future<void> toggleZoomAt(Offset focus) async => focuses.add(focus);
}

Future<void> _doubleTap(WidgetTester tester, Offset at) async {
  await tester.tapAt(at);
  await tester.pump(const Duration(milliseconds: 50));
  await tester.tapAt(at);
  await tester.pumpAndSettle();
}

void main() {
  test('a double tap zooms in from fit and back out from anywhere else', () {
    expect(DocumentZoomToggle.next(zoom: 1, fit: 1, max: 5), 2.5);
    expect(DocumentZoomToggle.next(zoom: 1, fit: 1, max: 2), 2);
    expect(DocumentZoomToggle.next(zoom: 3.2, fit: 1, max: 5), 1);
  });

  testWidgets('a double tap reaches the zoom of any viewer at the tap', (
    tester,
  ) async {
    final zoom = _Zoom();
    var taps = 0;
    await tester.pumpWidget(
      DocumentDoubleTapZoom(
        zoom: zoom,
        child: GestureDetector(
          onTap: () => taps++,
          child: const SizedBox.expand(),
        ),
      ),
    );

    await _doubleTap(tester, const Offset(120, 300));

    expect(zoom.focuses, [const Offset(120, 300)]);
    expect(taps, 0);
  });
}
