import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reader_documents/features/documents/data/models/document_file.dart';
import 'package:reader_documents/features/documents/presentation/viewer/contract/document_viewer_controller.dart';
import 'package:reader_documents/features/documents/presentation/viewer/fb2/fb2_blocks.dart';
import 'package:reader_documents/features/documents/presentation/viewer/fb2/fb2_document.dart';
import 'package:reader_documents/features/documents/presentation/viewer/fb2/fb2_document_viewer.dart';

import '../../helpers/test_app.dart';

const _chapters = 40;
const _paragraphsPerChapter = 60;

String _book() {
  final body = StringBuffer();
  for (var chapter = 0; chapter < _chapters; chapter++) {
    body.write('<section><title><p>Chapter $chapter</p></title>');
    for (var paragraph = 0; paragraph < _paragraphsPerChapter; paragraph++) {
      body.write(
        '<p>Paragraph $chapter.$paragraph of a long book that keeps going '
        'so every line wraps a few times on a phone screen.</p>',
      );
    }
    body.write('</section>');
  }
  return '''<?xml version="1.0" encoding="utf-8"?>
<FictionBook xmlns="http://www.gribuser.ru/xml/fictionbook/2.0">
  <description><title-info><book-title>Long</book-title></title-info></description>
  <body>$body</body>
</FictionBook>''';
}

final class _Opened {
  DocumentViewerController? controller;
  double fraction = 0;
}

Future<_Opened> _open(WidgetTester tester, {double initial = 0}) async {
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
      Fb2DocumentViewer(
        file: file,
        initialReadingFraction: initial,
        onReadingFractionChanged: (fraction) => opened.fraction = fraction,
        onReady: (controller) => opened.controller = controller,
        onBackgroundTap: () => false,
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
        .widget<FutureBuilder<Fb2Document>>(
          find.byType(FutureBuilder<Fb2Document>),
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
      find.byType(Fb2BlockView).evaluate().length,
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
}
