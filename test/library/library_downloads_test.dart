import 'dart:async';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:reader_documents/core/ui_kit/ui_kit.dart';
import 'package:reader_documents/features/documents/application/documents_providers.dart';
import 'package:reader_documents/features/documents/data/models/document_file.dart';
import 'package:reader_documents/features/documents/data/models/document_origin.dart';
import 'package:reader_documents/features/library/application/library_downloads_notifier.dart';
import 'package:reader_documents/features/library/application/library_providers.dart';
import 'package:reader_documents/features/library/data/models/library_book.dart';
import 'package:reader_documents/features/library/data/models/library_format.dart';
import 'package:reader_documents/features/library/data/network/network_client.dart';
import 'package:reader_documents/features/library/presentation/downloads/library_downloads_indicator.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_app.dart';
import 'library_fakes.dart';

class _RecordingDocumentsNotifier extends DocumentsNotifier {
  final List<String> imported = [];

  @override
  Future<List<DocumentFile>> build() async => const [];

  @override
  Future<DocumentFile> import(
    String sourcePath, {
    required DocumentOrigin origin,
    bool consumeSource = false,
    String? fileName,
  }) async {
    imported.add(sourcePath);
    return DocumentFile(
      path: '/library/${sourcePath.split('/').last}',
      name: sourcePath.split('/').last,
      type: DocumentType.pdf,
      sizeBytes: 4,
      modifiedAt: DateTime(2026),
    );
  }
}

final _file = LibraryFile(
  name: 'war.pdf',
  format: LibraryFormat.pdf,
  url: Uri.parse('https://example.org/war.pdf'),
);
final _book = book('a', '1');

void main() {
  late Directory temp;
  late _RecordingDocumentsNotifier documents;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    temp = await Directory.systemTemp.createTemp('downloads');
    documents = _RecordingDocumentsNotifier();
  });
  tearDown(() async {
    if (await temp.exists()) await temp.delete(recursive: true);
  });

  List<Override> overrides(FakeLibraryRepository repository) => [
    libraryRepositoryProvider.overrideWithValue(repository),
    documentsProvider.overrideWith(() => documents),
  ];

  ProviderContainer container(FakeLibraryRepository repository) {
    final container = ProviderContainer(overrides: overrides(repository));
    addTearDown(container.dispose);
    return container;
  }

  /// A download that reports half, then waits for [release].
  FakeLibraryRepository gatedRepository(Completer<void> release) =>
      FakeLibraryRepository()
        ..onDownload = (book, file, onProgress, cancel) async {
          onProgress?.call(0.5);
          final done = await Future.any([
            release.future.then((_) => true),
            if (cancel != null) cancel.then((_) => false),
          ]);
          if (!done) throw const NetworkCancelledException();
          final result = File('${temp.path}/War.pdf');
          await result.writeAsString('%PDF');
          return result;
        };

  test('runs in the background and lands in Documents', () async {
    final release = Completer<void>();
    final c = container(gatedRepository(release));
    final notifier = c.read(libraryDownloadsProvider.notifier);

    final download = notifier.start(_book, _file);
    await Future<void>.delayed(Duration.zero);

    expect(c.read(activeLibraryDownloadsProvider), 1);
    expect(c.read(libraryDownloadsProgressProvider), 0.5);

    release.complete();
    final document = await download;

    expect(document?.name, 'War.pdf');
    expect(documents.imported.single, endsWith('War.pdf'));
    expect(File('${temp.path}/War.pdf').existsSync(), isFalse);
    final entry = c.read(libraryDownloadsProvider)[_file.key]!;
    expect(entry.status, LibraryDownloadStatus.done);
    expect(c.read(activeLibraryDownloadsProvider), 0);
  });

  test('records failures instead of throwing, and retries', () async {
    var attempts = 0;
    final repository = FakeLibraryRepository()
      ..onDownload = (book, file, onProgress, cancel) async {
        if (attempts++ == 0) throw const NetworkException('offline');
        final result = File('${temp.path}/War.pdf');
        await result.writeAsString('%PDF');
        return result;
      };
    final c = container(repository);
    final notifier = c.read(libraryDownloadsProvider.notifier);

    expect(await notifier.start(_book, _file), isNull);
    expect(
      c.read(libraryDownloadsProvider)[_file.key]!.status,
      LibraryDownloadStatus.failed,
    );

    expect(await notifier.retry(_file.key), isNotNull);
    expect(
      c.read(libraryDownloadsProvider)[_file.key]!.status,
      LibraryDownloadStatus.done,
    );
  });

  test('cancelling drops the entry', () async {
    final c = container(gatedRepository(Completer<void>()));
    final notifier = c.read(libraryDownloadsProvider.notifier);

    final download = notifier.start(_book, _file);
    await Future<void>.delayed(Duration.zero);
    notifier.cancel(_file.key);

    expect(await download, isNull);
    expect(c.read(libraryDownloadsProvider), isEmpty);
    expect(documents.imported, isEmpty);
  });

  testWidgets('the shell indicator and toasts follow a download anywhere', (
    tester,
  ) async {
    final release = Completer<void>();
    final repository = gatedRepository(release);
    late WidgetRef shellRef;

    await pumpTestApp(
      tester,
      LibraryDownloadsListener(
        child: Consumer(
          builder: (context, ref, _) {
            shellRef = ref;
            return const Center(child: LibraryDownloadsButton());
          },
        ),
      ),
      wrapApp: (app) =>
          ProviderScope(overrides: overrides(repository), child: app),
    );
    expect(find.byType(AppProgressRing), findsNothing);

    await tester.runAsync(() async {
      unawaited(
        shellRef.read(libraryDownloadsProvider.notifier).start(_book, _file),
      );
      await Future<void>.delayed(const Duration(milliseconds: 10));
    });
    await tester.pump();

    expect(find.byType(AppProgressRing), findsOneWidget);
    expect(find.text('Download started'), findsOneWidget);

    await tester.runAsync(() async {
      release.complete();
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
    await tester.pump();

    expect(find.byType(AppProgressRing), findsNothing);
    expect(find.text('Added to Documents'), findsOneWidget);
    expect(find.text('OPEN'), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 10));
  });
}
