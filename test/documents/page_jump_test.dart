import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reader_documents/features/documents/application/controllers/document_bookmarks_controller.dart';
import 'package:reader_documents/features/documents/application/controllers/document_highlights_controller.dart';
import 'package:reader_documents/features/documents/application/controllers/document_page_trail.dart';
import 'package:reader_documents/features/documents/data/repositories/bookmarks_repository.dart';
import 'package:reader_documents/features/documents/data/repositories/highlights_repository.dart';
import 'package:reader_documents/features/documents/presentation/viewer/common/document_fast_scroller.dart';
import 'package:reader_documents/features/documents/presentation/viewer/common/document_notes.dart';
import 'package:reader_documents/features/documents/data/models/document_outline_node.dart';
import 'package:reader_documents/features/documents/presentation/viewer/common/document_page_jump_sheet.dart';
import 'package:reader_documents/features/documents/presentation/viewer/common/document_page_return.dart';
import 'package:reader_documents/features/documents/presentation/viewer/contract/document_viewer_controller.dart';
import 'package:reader_documents/features/documents/presentation/viewer/contract/trailed_viewer_controller.dart';

import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_app.dart';

class _FakeViewer extends DocumentViewerController
    implements DocumentPageNavigation {
  _FakeViewer(this.page);

  int page;

  @override
  DocumentPageNavigation get pageNavigation => this;

  @override
  int? get currentPage => page;

  @override
  int get pageCount => 128;

  @override
  List<DocumentOutlineNode> get outline => const [
    DocumentOutlineNode(title: 'Finance', pageNumber: 41, children: []),
    DocumentOutlineNode(title: 'Risks', pageNumber: 80, children: []),
  ];

  @override
  Future<void> goToPage(int pageNumber) async {
    page = pageNumber;
    notifyListeners();
  }

  @override
  Widget buildPageThumbnail(
    BuildContext context,
    int pageNumber, {
    required bool isCurrent,
  }) => const SizedBox();
}

class _Clock {
  DateTime now = DateTime(2026);

  void advance(Duration duration) => now = now.add(duration);
}

void main() {
  group('page trail', () {
    late _Clock clock;
    late DocumentPageTrail trail;

    setUp(() {
      clock = _Clock();
      trail = DocumentPageTrail(clock: () => clock.now);
    });

    tearDown(() => trail.dispose());

    test('a jump remembers where the reader was', () {
      trail.recordJump(from: 12, to: 87);
      trail.onPageChanged(87);

      expect(trail.returnPage, 12);
    });

    test('dragging through pages keeps the first origin', () {
      for (final (from, to) in [(12, 30), (30, 55), (55, 87)]) {
        trail.recordJump(from: from, to: to);
        trail.onPageChanged(to);
        clock.advance(const Duration(milliseconds: 100));
      }

      expect(trail.returnPage, 12);
    });

    test('a slider moving page by page still remembers the start', () {
      for (var page = 12; page < 40; page++) {
        trail.recordJump(from: page, to: page + 1);
        trail.onPageChanged(page + 1);
        clock.advance(const Duration(milliseconds: 30));
      }

      expect(trail.returnPage, 12);
    });

    test('dragging back to the start leaves nothing to return to', () {
      for (final (from, to) in [(12, 13), (13, 30), (30, 13), (13, 12)]) {
        trail.recordJump(from: from, to: to);
        trail.onPageChanged(to);
      }

      expect(trail.returnPage, isNull);
    });

    test('reading at the new place makes the next jump a new origin', () {
      trail.recordJump(from: 12, to: 87);
      trail.onPageChanged(87);
      clock.advance(const Duration(minutes: 3));
      trail.onPageChanged(90);
      trail.recordJump(from: 90, to: 3);

      expect(trail.returnPage, 90);
    });

    test('scrolling back to the origin by hand clears it', () {
      trail.recordJump(from: 12, to: 87);
      for (final page in [87, 40, 13]) {
        trail.onPageChanged(page);
      }

      expect(trail.returnPage, isNull);
    });

    test('pages passed on the way to a jump do not clear it', () {
      trail.recordJump(from: 12, to: 87);
      for (final page in [13, 40, 87]) {
        trail.onPageChanged(page);
      }

      expect(trail.returnPage, 12);
    });

    test('going back offers the way forward again', () {
      trail.recordJump(from: 12, to: 87);
      trail.onPageChanged(87);

      expect(trail.swapReturn(87), 12);
      trail.onPageChanged(12);
      expect(trail.returnPage, 87);
    });
  });

  testWidgets('jump sheet goes to a typed page and the pill returns', (
    tester,
  ) async {
    final viewer = _FakeViewer(12);
    final trail = DocumentPageTrail();
    final controller = TrailedViewerController(viewer, trail);
    viewer.addListener(() => trail.onPageChanged(viewer.page));
    addTearDown(() {
      trail.dispose();
      viewer.dispose();
    });

    await pumpTestApp(
      tester,
      Builder(
        builder: (context) => Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            DocumentPageReturn(
              trail: trail,
              onReturn: controller.returnToPrevious,
            ),
            GestureDetector(
              onTap: () => DocumentPageJumpSheet.show(
                context: context,
                pages: controller.pageNavigation!,
                bookmarks: const [],
              ),
              child: const Text('open'),
            ),
          ],
        ),
      ),
    );

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('of 128'), findsOneWidget);

    await tester.enterText(find.byType(EditableText), '87');
    await tester.pump();
    expect(find.text('Risks'), findsOneWidget);

    await tester.tap(find.text('Go'));
    await tester.pumpAndSettle();
    expect(viewer.page, 87);
    expect(find.text('Back to page 12'), findsOneWidget);

    await tester.tap(find.text('Back to page 12'));
    await tester.pumpAndSettle();
    expect(viewer.page, 12);
    expect(find.text('Back to page 87'), findsOneWidget);
  });

  testWidgets('navigator groups pages by chapter and opens a tapped page', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final viewer = _FakeViewer(45);
    final bookmarks = DocumentBookmarksController(
      const BookmarksRepository(),
      'a.pdf',
    );
    final highlights = DocumentHighlightsController(
      const HighlightsRepository(),
      'a.pdf',
    );
    addTearDown(() {
      viewer.dispose();
      bookmarks.dispose();
      highlights.dispose();
    });

    await pumpTestApp(
      tester,
      Builder(
        builder: (context) => GestureDetector(
          onTap: () => DocumentNavigatorSheet.show(
            context: context,
            controller: viewer,
            bookmarks: bookmarks,
            highlights: highlights,
            tab: DocumentNavigatorTab.pages,
          ),
          child: const Text('open'),
        ),
      ),
    );

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('Finance'), findsOneWidget);
    expect(find.text('41–79'), findsOneWidget);

    await tester.tap(find.text('44'));
    await tester.pumpAndSettle();
    expect(viewer.page, 44);
    expect(find.text('Finance'), findsNothing);
  });

  testWidgets(
    'edge handle appears on scroll, drags through pages, then hides',
    (tester) async {
      final viewer = _FakeViewer(12);
      final activity = DocumentScrollActivity();
      addTearDown(() {
        viewer.dispose();
        activity.dispose();
      });
      await pumpTestApp(
        tester,
        Align(
          alignment: Alignment.centerRight,
          child: SizedBox(
            width: DocumentFastScroller.width,
            height: 500,
            child: DocumentFastScroller(pages: viewer, activity: activity),
          ),
        ),
      );
      final handle = find.byKey(const ValueKey('documentFastScrollHandle'));

      await tester.drag(handle, const Offset(0, 300), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(viewer.page, 12);

      activity.report(const Offset(1, 12));
      await tester.pump();
      final gesture = await tester.startGesture(tester.getCenter(handle));
      await gesture.moveBy(const Offset(0, 20));
      await gesture.moveBy(const Offset(0, 400));
      await tester.pump();
      expect(viewer.page, 128);
      expect(find.text('Risks'), findsOneWidget);

      await gesture.up();
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      await tester.drag(handle, const Offset(0, -300), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(viewer.page, 128);
    },
  );

  test('the trail wrapper keeps chapter navigation of text books', () {
    final viewer = _SectionedViewer();
    final trail = DocumentPageTrail();
    addTearDown(trail.dispose);

    expect(
      TrailedViewerController(viewer, trail).sectionNavigation,
      same(viewer),
    );
  });
}

class _SectionedViewer extends DocumentViewerController
    implements DocumentSectionNavigation {
  @override
  DocumentSectionNavigation get sectionNavigation => this;

  @override
  List<DocumentSection> get sections => const [
    DocumentSection(title: 'Chapter 1', depth: 1),
  ];

  @override
  int? get currentSection => 0;

  @override
  Future<void> goToSection(int index) async {}
}
