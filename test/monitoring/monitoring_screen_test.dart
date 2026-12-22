import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/features/documents/data/models/document_file.dart';
import 'package:reader_documents/features/monitoring/application/monitoring_providers.dart';
import 'package:reader_documents/features/monitoring/application/storage_usage.dart';
import 'package:reader_documents/features/monitoring/presentation/monitoring_screen.dart';

import '../helpers/test_app.dart';

DocumentFile _file(String name, int size) => DocumentFile(
  path: '/library/$name',
  name: name,
  type: DocumentType.fromPath(name),
  sizeBytes: size,
  modifiedAt: DateTime(2026),
);

void main() {
  testWidgets('shows the split by format and focuses a format on tap', (
    tester,
  ) async {
    final usage = StorageUsage.from([
      _file('book.pdf', 3 * 1024 * 1024),
      _file('notes.docx', 1024 * 1024),
    ], cacheBytes: 1024);
    await pumpTestApp(
      tester,
      const MonitoringScreen(),
      wrapApp: (app) => ProviderScope(
        overrides: [storageUsageProvider.overrideWith((ref) async => usage)],
        child: app,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Monitoring'), findsOneWidget);
    expect(find.text('4.0 MB'), findsWidgets);
    expect(find.text('PDF'), findsOneWidget);

    final docx = find.text('DOCX');
    await tester.ensureVisible(docx);
    await tester.pumpAndSettle();
    await tester.tap(docx);
    await tester.pumpAndSettle();

    expect(find.text('25%'), findsOneWidget);
  });

  testWidgets('a long legend label wraps on a narrow screen', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final usage = StorageUsage.from([
      for (final (index, name) in [
        'a.pdf',
        'b.docx',
        'c.djvu',
        'd.epub',
        'e.doc',
        'f.txt',
        'g.fb2',
        'h.mobi',
        'i.md',
        'j.rtf',
        'k.png',
        'l.dart',
      ].indexed)
        _file(name, (12 - index) * 1024 * 1024),
    ], cacheBytes: 0);
    await pumpTestApp(
      tester,
      const MonitoringScreen(),
      wrapApp: (app) => ProviderScope(
        overrides: [storageUsageProvider.overrideWith((ref) async => usage)],
        child: app,
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });

  testWidgets('the loading skeleton takes the same space as the data', (
    tester,
  ) async {
    Future<List<Size>> sizes(Future<StorageUsage> Function() load) async {
      await pumpTestApp(
        tester,
        const MonitoringScreen(),
        wrapApp: (app) => ProviderScope(
          overrides: [storageUsageProvider.overrideWith((ref) => load())],
          child: app,
        ),
      );
      await tester.pump(const Duration(seconds: 1));
      final cards = [
        tester.getSize(find.byType(AppCard)),
        tester.getSize(find.byType(AppListGroup)),
      ];
      await tester.pumpWidget(const SizedBox());
      return cards;
    }

    final loading = await sizes(() => Completer<StorageUsage>().future);
    final loaded = await sizes(
      () async => StorageUsage.from([
        _file('book.pdf', 3 * 1024 * 1024),
        _file('notes.docx', 1024 * 1024),
        _file('scan.djvu', 2 * 1024 * 1024),
      ], cacheBytes: 1024),
    );

    expect(loading, loaded);
  });
}
