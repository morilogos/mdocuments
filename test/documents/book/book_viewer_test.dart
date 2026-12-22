import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reader_documents/features/documents/data/models/document_file.dart';
import 'package:reader_documents/features/documents/presentation/viewer/contract/document_viewer_controller.dart';
import 'package:reader_documents/features/documents/presentation/viewer/book/book_blocks.dart';
import 'package:reader_documents/features/documents/presentation/viewer/book/book_document.dart';
import 'package:reader_documents/features/documents/presentation/viewer/book/book_document_viewer.dart';
import 'package:reader_documents/features/documents/presentation/viewer/book/book_reading_position.dart';
import 'package:reader_documents/features/documents/presentation/viewer/book/paged/book_paged_controller.dart';

import '../../helpers/test_app.dart';

const _pixel =
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=';
const _chapters = 40;
const _paragraphsPerChapter = 60;

String _book() {
  final body = StringBuffer();
  for (var chapter = 0; chapter < _chapters; chapter++) {
    body.write('<section><title><p>Chapter $chapter</p></title>');
    if (chapter == 0) {
      body.write('<p>Marked<a l:href="#n1" type="note">[1]</a> line.</p>');
      body.write('<image l:href="#pic.png"/>');
    }
    for (var paragraph = 0; paragraph < _paragraphsPerChapter; paragraph++) {
      body.write(
        '<p>Paragraph $chapter.$paragraph of a long book that keeps going '
        'so every line wraps a few times on a phone screen.</p>',
      );
    }
    body.write('</section>');
  }
  return '''<?xml version="1.0" encoding="utf-8"?>
<FictionBook xmlns="http://www.gribuser.ru/xml/fictionbook/2.0" xmlns:l="http://www.w3.org/1999/xlink">
  <description><title-info><book-title>Long</book-title><coverpage><image l:href="#pic.png"/></coverpage></title-info></description>
  <body>$body</body>
  <body name="notes"><section id="n1"><p>Footnote text</p></section></body>
  <binary id="pic.png" content-type="image/png">$_pixel</binary>
</FictionBook>''';
}

final class _Opened {
  DocumentViewerController? controller;
  double fraction = 0;
  int backgroundTaps = 0;
}

Future<_Opened> _open(
  WidgetTester tester, {
  double initial = 0,
  bool paged = false,
}) async {
  final opened = _Opened();
  final directory = Directory.systemTemp.createTempSync('fb2_viewer');
  addTearDown(() => directory.deleteSync(recursive: true));
  final source = File('${directory.path}/long.fb2')..writeAsStringSync(_book());
  final file = DocumentFile(
    path: source.path,
    name: 'long.fb2',
    type: DocumentType.fb2,
    sizeBytes: source.lengthSync(),
    modifiedAt: source.lastModifiedSync(),
  );

  await tester.runAsync(() async {
    await pumpTestApp(
      tester,
      BookDocumentViewer(
        file: file,
        initialReadingFraction: initial,
        paged: paged,
        onReadingFractionChanged: (fraction) => opened.fraction = fraction,
        onReady: (controller) => opened.controller = controller,
        onBackgroundTap: () {
          opened.backgroundTaps++;
          return true;
        },
        buildContextMenu: (_, _, _) => null,
        buildErrorBanner: (
          _, {
          required isPasswordProtected,
          required onBack,
        }) => const Text('error'),
        buildLoadingBanner: (_) => const Text('loading'),
      ),
    );
    await tester
        .widget<FutureBuilder<BookDocument>>(
          find.byType(FutureBuilder<BookDocument>),
        )
        .future;
  });
  await tester.pumpAndSettle();
  return opened;
}

void main() {
  testWidgets('builds only the paragraphs near the viewport', (tester) async {
    await _open(tester);

    expect(find.text('loading'), findsNothing);
    expect(find.textContaining('Paragraph 0.0 '), findsOneWidget);
    expect(
      find.byType(BookBlockView).evaluate().length,
      lessThan(_chapters * _paragraphsPerChapter ~/ 20),
    );
  });

  testWidgets('restores the saved reading position', (tester) async {
    final opened = await _open(tester, initial: 0.5);
    final scroll = opened.controller!.scrollNavigation!;

    expect(scroll.readProgress, closeTo(0.5, 0.02));
    expect(
      find.textContaining('Paragraph ${_chapters ~/ 2 - 1}.'),
      findsWidgets,
    );
    expect(find.textContaining('Paragraph 0.0 '), findsNothing);
  });

  testWidgets('jumps to a chapter and reports it as current', (tester) async {
    final opened = await _open(tester);
    final sections = opened.controller!.sectionNavigation!;
    const target = 30;

    expect(sections.sections, hasLength(_chapters));
    await tester.runAsync(() => sections.goToSection(target));
    await tester.pumpAndSettle();

    expect(find.text('Chapter $target'), findsOneWidget);
    expect(sections.currentSection, target);
  });

  testWidgets('toggles the bars on a tap in the margin or the text', (
    tester,
  ) async {
    final opened = await _open(tester);
    final paragraph = tester.getRect(find.text('Long'));

    await tester.tapAt(Offset(paragraph.left / 2, paragraph.center.dy));
    await tester.pumpAndSettle();
    await tester.tapAt(paragraph.center);
    await tester.pumpAndSettle();

    expect(opened.backgroundTaps, 2);
  });

  testWidgets('opens a note instead of toggling the bars', (tester) async {
    final opened = await _open(tester);

    await tester.tapOnText(find.textRange.ofSubstring('[1]'));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('Footnote text', findRichText: true),
      findsOneWidget,
    );
    expect(opened.backgroundTaps, 0);
  });

  group('pages', () {
    BookPagedController pagedOf(_Opened opened) =>
        opened.controller! as BookPagedController;

    Future<void> swipe(WidgetTester tester, double dx) async {
      await tester.fling(find.byType(PageView), Offset(dx, 0), 1000);
      await tester.pumpAndSettle();
    }

    testWidgets('turns pages with swipes and edge taps', (tester) async {
      final opened = await _open(tester, paged: true);
      final pages = pagedOf(opened);
      const origin = BookPagedController.originPage;
      final width = tester.getSize(find.byType(PageView)).width;

      expect(pages.chain.startOf(origin), BookReadingPosition.start);
      await swipe(tester, width / 2);
      expect(pages.page, origin);

      await swipe(tester, -width / 2);
      expect(pages.page, origin + 1);
      expect(
        pages.chain.startOf(origin + 1),
        const BookReadingPosition(item: 1, within: 0),
      );

      final before = pages.readProgress;
      await tester.tapAt(Offset(width - 8, 400));
      await tester.pumpAndSettle();
      expect(pages.page, origin + 2);
      expect(pages.readProgress, greaterThan(before));
      expect(opened.fraction, pages.readProgress);

      await tester.tapAt(const Offset(8, 400));
      await tester.pumpAndSettle();
      expect(pages.page, origin + 1);
      expect(opened.backgroundTaps, 0);
    });

    testWidgets('restores the position, pages back and jumps to chapters', (
      tester,
    ) async {
      final opened = await _open(tester, initial: 0.5, paged: true);
      final pages = pagedOf(opened);
      const origin = BookPagedController.originPage;
      final width = tester.getSize(find.byType(PageView)).width;

      expect(pages.readProgress, closeTo(0.5, 0.02));
      final start = pages.chain.startOf(origin)!;

      await swipe(tester, width / 2);
      expect(pages.page, origin - 1);
      final previous = pages.chain.startOf(origin - 1)!;
      final count = pages.document.itemCount;
      expect(previous.fractionOf(count), lessThan(start.fractionOf(count)));
      expect(pages.chain.startOf(origin), start);

      await tester.runAsync(() => pages.goToSection(30));
      await tester.pumpAndSettle();
      expect(pages.currentSection, 30);
      expect(pages.chain.startOf(pages.page)?.within, 0);
    });
  });
}
