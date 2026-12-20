import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reader_documents/features/documents/application/continue_reading_tile.dart';
import 'package:reader_documents/features/documents/application/documents_providers.dart';
import 'package:reader_documents/features/documents/data/models/document_file.dart';
import 'package:reader_documents/features/documents/presentation/actions/continue_reading_tile_publisher.dart';

final class _Documents extends DocumentsNotifier {
  _Documents(this.files);

  final List<DocumentFile> files;

  @override
  Future<List<DocumentFile>> build() async => files;
}

final class _RecentlyOpened extends RecentlyOpenedNotifier {
  _RecentlyOpened(this.dates);

  final Map<String, DateTime> dates;

  @override
  Future<Map<String, DateTime>> build() async => dates;
}

final class _Titles extends DocumentTitlesNotifier {
  _Titles(this.titles);

  final Map<String, String> titles;

  @override
  Future<Map<String, String>> build() async => titles;
}

void main() {
  const channel = MethodChannel(
    'uz.freyzan.mdocumentsmanager/continue_reading_tile',
  );
  late bool previousSupported;

  setUp(() {
    previousSupported = ContinueReadingTile.supported;
    ContinueReadingTile.supported = true;
    ContinueReadingTile.takePending();
  });

  tearDown(() {
    ContinueReadingTile.supported = previousSupported;
    ContinueReadingTile.takePending();
  });

  test('tile open is emitted and kept until taken without listeners', () {
    final opened = <String>[];
    final subscription = ContinueReadingTile.opened.listen(opened.add);
    addTearDown(subscription.cancel);

    ContinueReadingTile.handleOpen('/documents/report.pdf');

    expect(opened, ['/documents/report.pdf']);
    expect(ContinueReadingTile.takePending(), isNull);
  });

  test('cold tile open is kept until the app takes it', () {
    ContinueReadingTile.handleOpen('/documents/report.pdf');

    expect(ContinueReadingTile.takePending(), '/documents/report.pdf');
    expect(ContinueReadingTile.takePending(), isNull);
  });

  testWidgets('native open signal claims the stored path once', (tester) async {
    var stored = '/documents/report.pdf';
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
      call,
    ) async {
      if (call.method != 'takeOpen') return null;
      final path = stored;
      stored = '';
      return path;
    });
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        null,
      ),
    );
    final opened = <String>[];
    final subscription = ContinueReadingTile.opened.listen(opened.add);
    addTearDown(subscription.cancel);

    await ContinueReadingTile.claim();
    await ContinueReadingTile.claim();

    expect(opened, ['/documents/report.pdf']);
  });

  testWidgets('publishes reading progress through the platform channel', (
    tester,
  ) async {
    final calls = <MethodCall>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
      call,
    ) async {
      calls.add(call);
      return null;
    });
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        null,
      ),
    );

    await ContinueReadingTile.update(
      const ContinueReadingSnapshot(
        path: '/documents/report.pdf',
        title: 'Отчёт',
        format: 'PDF',
        page: 134,
        pageCount: 412,
        fraction: 0.325,
      ),
    );

    expect(calls, hasLength(1));
    expect(calls.single.method, 'update');
    expect(calls.single.arguments, {
      'path': '/documents/report.pdf',
      'title': 'Отчёт',
      'format': 'PDF',
      'page': 134,
      'pageCount': 412,
      'percent': 33,
      'coverPath': null,
    });
  });

  testWidgets('maps add-tile results', (tester) async {
    final results = {
      'added': ContinueReadingTileAddResult.added,
      'already_added': ContinueReadingTileAddResult.alreadyAdded,
      'not_added': ContinueReadingTileAddResult.notAdded,
      'error': ContinueReadingTileAddResult.error,
    };
    for (final MapEntry(key: value, value: expected) in results.entries) {
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        (call) async => value,
      );
      expect(
        await ContinueReadingTile.requestAdd('Continue reading'),
        expected,
      );
    }
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        null,
      ),
    );
  });

  testWidgets('publishes the most recent document with its title', (
    tester,
  ) async {
    final calls = <MethodCall>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
      call,
    ) async {
      calls.add(call);
      return null;
    });
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        null,
      ),
    );

    final file = DocumentFile(
      path: '/documents/report.pdf',
      name: 'report.pdf',
      type: DocumentType.pdf,
      sizeBytes: 0,
      modifiedAt: DateTime(2025),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          documentsProvider.overrideWith(() => _Documents([file])),
          recentlyOpenedProvider.overrideWith(
            () => _RecentlyOpened({file.path: DateTime(2025)}),
          ),
          documentTitlesProvider.overrideWith(
            () => _Titles({file.path: 'Отчёт'}),
          ),
        ],
        child: const ContinueReadingTilePublisher(),
      ),
    );
    await tester.pumpAndSettle();

    expect(calls, isNotEmpty);
    expect(calls.last.method, 'update');
    expect(calls.last.arguments, {
      'path': file.path,
      'title': 'Отчёт',
      'format': 'PDF',
      'page': null,
      'pageCount': null,
      'percent': null,
      'coverPath': null,
    });
  });
}
