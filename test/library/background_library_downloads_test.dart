import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reader_documents/features/documents/application/documents_providers.dart';
import 'package:reader_documents/features/documents/data/models/document_file.dart';
import 'package:reader_documents/features/documents/data/models/document_origin.dart';
import 'package:reader_documents/features/library/application/library_downloads_notifier.dart';
import 'package:reader_documents/features/library/application/library_providers.dart';
import 'package:reader_documents/features/library/data/device/background_library_downloads.dart';
import 'package:reader_documents/features/library/data/models/library_book.dart';
import 'package:reader_documents/features/library/data/models/library_format.dart';

const _book = LibraryBook(apiId: 'archive', id: '1', title: 'War');
final _file = LibraryFile(
  name: 'source.pdf',
  format: LibraryFormat.pdf,
  url: Uri.parse('https://example.org/war.pdf'),
);

class _Downloads implements BackgroundLibraryDownloads {
  _Downloads(this.directory);

  final Directory directory;
  final tasks = <int, BackgroundDownloadTask>{};
  final imported = Completer<String>();
  Completer<void>? enqueueGate;
  int nextId = 1;

  @override
  Future<BackgroundDownloadTask> enqueue(
    LibraryBook book,
    LibraryFile file,
  ) async {
    final id = nextId++;
    final task = BackgroundDownloadTask(
      id: id,
      book: book,
      file: file,
      path: '${directory.path}/$id.pdf',
      status: BackgroundDownloadStatus.downloading,
    );
    tasks[id] = task;
    await enqueueGate?.future;
    return task;
  }

  Future<void> finish(int id, String content) async {
    final task = tasks[id]!;
    await File(task.path).writeAsString(content);
    tasks[id] = BackgroundDownloadTask(
      id: task.id,
      book: task.book,
      file: task.file,
      path: task.path,
      status: BackgroundDownloadStatus.successful,
      progress: 1,
    );
  }

  @override
  Future<List<BackgroundDownloadTask>> list() async => tasks.values.toList();

  @override
  Future<void> markImported(int id, String path) async {
    final task = tasks[id]!;
    tasks[id] = BackgroundDownloadTask(
      id: task.id,
      book: task.book,
      file: task.file,
      path: task.path,
      status: BackgroundDownloadStatus.done,
      progress: 1,
      importedPath: path,
    );
    imported.complete(path);
  }

  @override
  Future<void> markFailed(int id) async {
    final task = tasks[id]!;
    tasks[id] = BackgroundDownloadTask(
      id: task.id,
      book: task.book,
      file: task.file,
      path: task.path,
      status: BackgroundDownloadStatus.failed,
    );
  }

  @override
  Future<void> remove(int id) async => tasks.remove(id);
}

class _Documents extends DocumentsNotifier {
  _Documents(this.directory);

  final Directory directory;

  @override
  Future<List<DocumentFile>> build() async => const [];

  @override
  Future<DocumentFile> import(
    String sourcePath, {
    required DocumentOrigin origin,
    bool consumeSource = false,
    String? fileName,
  }) async {
    final destination = File('${directory.path}/${fileName!}');
    await File(sourcePath).copy(destination.path);
    final stat = await destination.stat();
    return DocumentFile(
      path: destination.path,
      name: fileName,
      type: DocumentType.pdf,
      sizeBytes: stat.size,
      modifiedAt: stat.modified,
    );
  }
}

void main() {
  late Directory directory;
  late _Downloads downloads;

  setUp(() {
    directory = Directory.systemTemp.createTempSync('background_books');
    downloads = _Downloads(directory);
  });
  tearDown(() => directory.deleteSync(recursive: true));

  ProviderContainer container() => ProviderContainer(
    overrides: [
      backgroundLibraryDownloadsProvider.overrideWithValue(downloads),
      documentsProvider.overrideWith(() => _Documents(directory)),
    ],
  );

  test('a completed system download is imported after app restart', () async {
    final first = container();
    await first.read(libraryDownloadsProvider.notifier).start(_book, _file);
    expect(first.read(activeLibraryDownloadsProvider), 1);
    first.dispose();

    await downloads.finish(1, '%PDF-1.7');
    final restarted = container();
    addTearDown(restarted.dispose);
    restarted.read(libraryDownloadsProvider);
    final path = await downloads.imported.future.timeout(
      const Duration(seconds: 2),
    );
    await Future<void>.delayed(Duration.zero);

    expect(path, endsWith('/War.pdf'));
    expect(File(path).existsSync(), isTrue);
    expect(downloads.tasks[1]!.status, BackgroundDownloadStatus.done);
    expect(
      restarted.read(libraryDownloadsProvider)[_file.key]!.status,
      LibraryDownloadStatus.done,
    );
  });

  test('invalid downloaded content becomes a retryable failure', () async {
    final c = container();
    addTearDown(c.dispose);
    final notifier = c.read(libraryDownloadsProvider.notifier);
    await notifier.start(_book, _file);
    await downloads.finish(1, '<html>error</html>');
    await notifier.refresh();
    await Future<void>.delayed(Duration.zero);

    expect(downloads.tasks[1]!.status, BackgroundDownloadStatus.failed);
    expect(
      c.read(libraryDownloadsProvider)[_file.key]!.status,
      LibraryDownloadStatus.failed,
    );

    await notifier.retry(_file.key);
    expect(downloads.tasks.containsKey(1), isFalse);
    expect(downloads.tasks[2]!.status, BackgroundDownloadStatus.downloading);
  });

  test('cancelling removes the durable system job', () async {
    final c = container();
    addTearDown(c.dispose);
    final notifier = c.read(libraryDownloadsProvider.notifier);
    await notifier.start(_book, _file);
    notifier.cancel(_file.key);
    await Future<void>.delayed(Duration.zero);

    expect(downloads.tasks, isEmpty);
    expect(c.read(libraryDownloadsProvider), isEmpty);
  });

  test('cancelling before enqueue returns still removes the job', () async {
    downloads.enqueueGate = Completer<void>();
    final c = container();
    addTearDown(c.dispose);
    final notifier = c.read(libraryDownloadsProvider.notifier);

    final start = notifier.start(_book, _file);
    await Future<void>.delayed(Duration.zero);
    notifier.cancel(_file.key);
    downloads.enqueueGate!.complete();
    await start;

    expect(downloads.tasks, isEmpty);
    expect(c.read(libraryDownloadsProvider), isEmpty);
  });

  testWidgets('Android channel preserves book metadata and job ID', (
    tester,
  ) async {
    const channel = MethodChannel(
      'uz.freyzan.mdocumentsmanager/library_downloads',
    );
    final calls = <MethodCall>[];
    final record = {
      'id': 42,
      'key': _file.key,
      'url': _file.url.toString(),
      'apiId': _book.apiId,
      'bookId': _book.id,
      'title': _book.title,
      'fileName': _file.name,
      'format': _file.format.name,
      'sizeBytes': null,
      'path': '/downloads/42.pdf',
      'importedPath': null,
      'status': 'downloading',
      'progress': 0.5,
    };
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
      call,
    ) async {
      calls.add(call);
      return call.method == 'list' ? [record] : record;
    });
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        null,
      ),
    );
    const bridge = AndroidLibraryDownloads();

    final queued = await bridge.enqueue(_book, _file);
    final restored = (await bridge.list()).single;
    expect(queued.id, 42);
    expect(restored.book.title, 'War');
    expect(restored.file.key, _file.key);
    expect(restored.progress, 0.5);
    expect(calls.first.arguments, containsPair('format', 'pdf'));
  });
}
