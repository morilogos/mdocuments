import 'package:flutter/services.dart';

import '../models/library_book.dart';
import '../models/library_format.dart';

enum BackgroundDownloadStatus { downloading, successful, done, failed }

class BackgroundDownloadTask {
  const BackgroundDownloadTask({
    required this.id,
    required this.book,
    required this.file,
    required this.path,
    required this.status,
    this.progress,
    this.importedPath,
  });

  final int id;
  final LibraryBook book;
  final LibraryFile file;
  final String path;
  final BackgroundDownloadStatus status;
  final double? progress;
  final String? importedPath;

  factory BackgroundDownloadTask.fromMap(Map<Object?, Object?> values) {
    final format = LibraryFormat.values.byName(values['format'] as String);
    return BackgroundDownloadTask(
      id: values['id'] as int,
      book: LibraryBook(
        apiId: values['apiId'] as String,
        id: values['bookId'] as String,
        title: values['title'] as String,
      ),
      file: LibraryFile(
        name: values['fileName'] as String,
        format: format,
        url: Uri.parse(values['url'] as String),
        sizeBytes: values['sizeBytes'] as int?,
      ),
      path: values['path'] as String,
      status: BackgroundDownloadStatus.values.byName(
        values['status'] as String,
      ),
      progress: (values['progress'] as num?)?.toDouble(),
      importedPath: values['importedPath'] as String?,
    );
  }
}

abstract interface class BackgroundLibraryDownloads {
  Future<BackgroundDownloadTask> enqueue(LibraryBook book, LibraryFile file);
  Future<List<BackgroundDownloadTask>> list();
  Future<void> remove(int id);
  Future<void> markImported(int id, String path);
  Future<void> markFailed(int id);
}

class AndroidLibraryDownloads implements BackgroundLibraryDownloads {
  const AndroidLibraryDownloads();

  static const _channel = MethodChannel(
    'uz.freyzan.mdocumentsmanager/library_downloads',
  );

  @override
  Future<BackgroundDownloadTask> enqueue(
    LibraryBook book,
    LibraryFile file,
  ) async {
    final result = await _channel.invokeMapMethod<Object?, Object?>('enqueue', {
      'apiId': book.apiId,
      'bookId': book.id,
      'title': book.title,
      'fileName': file.name,
      'format': file.format.name,
      'url': file.url.toString(),
      'sizeBytes': file.sizeBytes,
    });
    return BackgroundDownloadTask.fromMap(result!);
  }

  @override
  Future<List<BackgroundDownloadTask>> list() async {
    final records = await _channel.invokeListMethod<Object?>('list') ?? [];
    return [
      for (final record in records)
        BackgroundDownloadTask.fromMap(
          (record as Map).cast<Object?, Object?>(),
        ),
    ];
  }

  @override
  Future<void> remove(int id) => _channel.invokeMethod<void>('remove', id);

  @override
  Future<void> markImported(int id, String path) =>
      _channel.invokeMethod<void>('markImported', {'id': id, 'path': path});

  @override
  Future<void> markFailed(int id) =>
      _channel.invokeMethod<void>('markFailed', id);
}
