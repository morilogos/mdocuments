import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/features/documents/data/models/document_outline_node.dart';
import 'package:reader_documents/features/documents/presentation/viewer/common/document_viewer_actions.dart';
import 'package:reader_documents/features/documents/presentation/viewer/common/document_viewer_bottom_bar.dart';
import 'package:reader_documents/features/documents/presentation/viewer/contract/document_viewer_controller.dart';

import '../helpers/test_app.dart';

class _FakeViewer extends DocumentViewerController
    implements DocumentPageNavigation, DocumentZoomControls {
  int page = 1;
  double _zoom = 1;
  final pagesVisited = <int>[];

  @override
  DocumentPageNavigation get pageNavigation => this;

  @override
  int? get currentPage => page;

  @override
  int get pageCount => 128;

  @override
  Future<void> goToPage(int pageNumber) async {
    pagesVisited.add(pageNumber);
    page = pageNumber;
    notifyListeners();
  }

  @override
  Widget buildPageThumbnail(
    BuildContext context,
    int pageNumber, {
    required bool isCurrent,
  }) => Text('thumbnail $pageNumber');

  @override
  DocumentZoomControls get zoomControls => this;

  @override
  double get zoom => _zoom;

  @override
  double get minZoom => 0.5;

  @override
  double get maxZoom => 3;

  @override
  Future<void> setZoom(double zoom) async {
    _zoom = zoom;
    notifyListeners();
  }

  @override
  Future<void> toggleZoomAt(Offset focus) => setZoom(maxZoom);

  @override
  List<DocumentOutlineNode> get outline => const [];
}

Future<_FakeViewer> _pump(
  WidgetTester tester, {
  void Function()? onView,
  void Function()? onNavigator,
  void Function()? onJump,
  GraphicsMode graphics = GraphicsMode.quality,
}) async {
  final viewer = _FakeViewer()..page = 54;
  addTearDown(viewer.dispose);
  await pumpTestApp(
    tester,
    Align(
      alignment: Alignment.bottomCenter,
      child: ListenableBuilder(
        listenable: viewer,
        builder: (context, _) => DocumentViewerBottomBar(
          controller: viewer,
          actions: DocumentViewerActions(
            openView: onView ?? () {},
            rotate: () {},
            openNavigator: onNavigator,
            openPageJump: onJump,
          ),
        ),
      ),
    ),
    graphics: graphics,
  );
  return viewer;
}

void main() {
  testWidgets('shows the current page on the scrubber thumb', (tester) async {
    await _pump(tester);
    expect(
      find.descendant(of: find.byType(AppSlider), matching: find.text('54')),
      findsOneWidget,
    );
  });

  testWidgets('scrubber jumps to the page under the finger', (tester) async {
    final viewer = await _pump(tester);

    final slider = tester.getRect(find.byType(AppSlider));
    await tester.tapAt(Offset(slider.right - 1, slider.center.dy));
    await tester.pumpAndSettle();

    expect(viewer.pagesVisited.last, 128);
    expect(
      find.descendant(of: find.byType(AppSlider), matching: find.text('128')),
      findsOneWidget,
    );
  });

  testWidgets('quality mode previews the page under the slider thumb', (
    tester,
  ) async {
    final viewer = await _pump(tester);
    expect(find.text('thumbnail 54'), findsNothing);

    final slider = tester.getRect(find.byType(AppSlider));
    final gesture = await tester.startGesture(slider.center);
    await tester.pump();
    expect(find.text('thumbnail 54'), findsOneWidget);
    expect(
      tester.getRect(find.byKey(const ValueKey('documentPagePreview'))).bottom,
      lessThan(slider.top),
    );

    await gesture.moveTo(Offset(slider.center.dx + 30, slider.center.dy));
    await gesture.moveTo(Offset(slider.right - 1, slider.center.dy));
    await tester.pump();
    expect(viewer.pagesVisited.last, 128);
    expect(find.text('thumbnail 128'), findsOneWidget);

    await gesture.up();
    await tester.pump();
    expect(find.text('thumbnail 128'), findsNothing);
  });

  testWidgets('compact preview stays inside a small screen at both ends', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 240);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await _pump(tester);

    final slider = tester.getRect(find.byType(AppSlider));
    final gesture = await tester.startGesture(
      Offset(slider.left + 1, slider.center.dy),
    );
    await tester.pump();

    void expectPreviewInsideScreen() {
      final preview = tester.getRect(
        find.byKey(const ValueKey('documentPagePreview')),
      );
      expect(preview.width, lessThanOrEqualTo(80));
      expect(preview.height, lessThanOrEqualTo(104));
      expect(preview.left, greaterThanOrEqualTo(0));
      expect(preview.top, greaterThanOrEqualTo(0));
      expect(preview.right, lessThanOrEqualTo(320));
      expect(preview.bottom, lessThan(slider.top));
    }

    expectPreviewInsideScreen();
    await gesture.moveTo(Offset(slider.center.dx, slider.center.dy));
    await gesture.moveTo(Offset(slider.right - 1, slider.center.dy));
    await tester.pump();
    expectPreviewInsideScreen();
    await gesture.up();
  });

  testWidgets('performance mode keeps the scrubber without a preview', (
    tester,
  ) async {
    final viewer = await _pump(tester, graphics: GraphicsMode.performance);
    final slider = tester.getRect(find.byType(AppSlider));
    final gesture = await tester.startGesture(slider.center);
    await tester.pump();
    await gesture.moveTo(Offset(slider.center.dx + 30, slider.center.dy));
    await gesture.moveTo(Offset(slider.right - 1, slider.center.dy));
    await tester.pump();

    expect(find.textContaining('thumbnail'), findsNothing);
    expect(viewer.pagesVisited.last, 128);
    await gesture.up();
  });

  testWidgets('switching graphics mode removes an open page preview', (
    tester,
  ) async {
    final viewer = _FakeViewer()..page = 54;
    addTearDown(viewer.dispose);
    var graphics = GraphicsMode.quality;
    late StateSetter updateGraphics;
    await pumpTestApp(
      tester,
      StatefulBuilder(
        builder: (context, setState) {
          updateGraphics = setState;
          return AppThemeScope(
            tokens: context.tokens.copyWith(graphics: graphics),
            child: Align(
              alignment: Alignment.bottomCenter,
              child: DocumentViewerBottomBar(
                controller: viewer,
                actions: DocumentViewerActions(openView: () {}, rotate: () {}),
              ),
            ),
          );
        },
      ),
    );

    final gesture = await tester.startGesture(
      tester.getCenter(find.byType(AppSlider)),
    );
    await tester.pump();
    expect(find.byKey(const ValueKey('documentPagePreview')), findsOneWidget);

    updateGraphics(() => graphics = GraphicsMode.performance);
    await tester.pump();
    expect(find.byKey(const ValueKey('documentPagePreview')), findsNothing);
    await gesture.up();

    updateGraphics(() => graphics = GraphicsMode.quality);
    await tester.pump();
    expect(find.byKey(const ValueKey('documentPagePreview')), findsNothing);
  });

  testWidgets('thumb opens the jump sheet, side buttons open tools', (
    tester,
  ) async {
    var views = 0;
    var navigators = 0;
    var jumps = 0;
    final viewer = await _pump(
      tester,
      onView: () => views++,
      onNavigator: () => navigators++,
      onJump: () => jumps++,
    );

    await tester.tap(
      find.descendant(of: find.byType(AppSlider), matching: find.text('54')),
    );
    await tester.tap(find.byIcon(AppIcons.tableOfContents));
    await tester.tap(find.byIcon(AppIcons.type));
    await tester.pumpAndSettle();

    expect(jumps, 1);
    expect(navigators, 1);
    expect(views, 1);
    expect(viewer.pagesVisited, isEmpty);
  });
}
