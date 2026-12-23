import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:reader_documents/features/achievements/application/achievement_tally_notifier.dart';
import 'package:reader_documents/features/achievements/data/achievement_tally_repository.dart';
import 'package:reader_documents/features/documents/application/documents_providers.dart';
import 'package:reader_documents/features/documents/data/models/document_file.dart';
import 'package:reader_documents/features/documents/data/models/document_origin.dart';
import 'package:reader_documents/features/notifications/application/notifications_notifier.dart';
import 'package:reader_documents/features/notifications/data/notification_event.dart';

import '../data/models/library_book.dart';
import '../data/device/background_library_downloads.dart';
import '../data/models/library_format.dart';
import '../data/network/network_client.dart';
import '../data/repositories/library_repository.dart';
import '../data/repositories/aggregated_library_repository.dart';
import 'library_providers.dart';

enum LibraryDownloadStatus { downloading, done, failed }

class LibraryDownload {
  const LibraryDownload({
    required this.book,
    required this.file,
    required this.status,
    this.progress,
    this.document,
    this.error,
  });

  final LibraryBook book;
  final LibraryFile file;
  final LibraryDownloadStatus status;

  /// 0..1, or `null` while the size is unknown.
  final double? progress;

  /// The library document created once the download completed.
  final DocumentFile? document;
  final Object? error;

  bool get isActive => status == LibraryDownloadStatus.downloading;

  LibraryDownload copyWith({
    LibraryDownloadStatus? status,
    double? progress,
    DocumentFile? document,
    Object? error,
  }) => LibraryDownload(
    book: book,
    file: file,
    status: status ?? this.status,
    progress: progress,
    document: document,
    error: error,
  );
}

/// Background downloads into the document library, keyed by
/// [LibraryFile.key].
///
/// App-wide and independent of any screen: a download keeps running while
/// the user browses other tabs, the shell shows its progress, and finished
/// entries stay listed until dismissed.
class LibraryDownloadsNotifier extends Notifier<Map<String, LibraryDownload>> {
  final Map<String, Completer<void>> _cancels = {};
  final Map<String, int> _systemIds = {};
  final Set<String> _startingKeys = {};
  final Set<String> _cancelStartingKeys = {};
  final Set<int> _removedIds = {};
  final Set<int> _importingIds = {};
  Timer? _poll;
  Future<void>? _refreshFuture;
  BackgroundLibraryDownloads? _background;

  @override
  Map<String, LibraryDownload> build() {
    _background = ref.read(backgroundLibraryDownloadsProvider);
    ref.onDispose(() {
      _poll?.cancel();
      for (final cancel in _cancels.values) {
        if (!cancel.isCompleted) cancel.complete();
      }
    });
    if (_background != null) Future.microtask(_refreshSystem);
    return const {};
  }

  /// Starts downloading [file] in the background and returns immediately
  /// after registering it. The returned future completes with the imported
  /// document, or `null` when cancelled or failed — failures are recorded
  /// in the state, never thrown, so callers may ignore the future.
  Future<DocumentFile?> start(LibraryBook book, LibraryFile file) async {
    final key = file.key;
    if (state[key]?.isActive ?? false) return null;
    if (_background != null) return _startSystem(book, file);

    final cancel = Completer<void>();
    _cancels[key] = cancel;
    _set(
      key,
      LibraryDownload(
        book: book,
        file: file,
        status: LibraryDownloadStatus.downloading,
      ),
    );

    File? temporary;
    try {
      temporary = await ref
          .read(libraryRepositoryProvider)
          .download(
            book,
            file,
            cancel: cancel.future,
            onProgress: (progress) => _progress(key, progress),
          );
      final document = await ref
          .read(documentsProvider.notifier)
          .import(temporary.path, origin: const DocumentOrigin.app());
      _update(
        key,
        (download) => download.copyWith(
          status: LibraryDownloadStatus.done,
          progress: 1,
          document: document,
        ),
      );
      await ref
          .read(achievementTallyProvider.notifier)
          .record(AchievementEvent.libraryDownload);
      await ref
          .read(notificationsProvider.notifier)
          .post(
            LibraryDocumentDownloaded(path: document.path, name: book.title),
          );
      return document;
    } on NetworkCancelledException {
      _remove(key);
      return null;
    } catch (error) {
      _update(
        key,
        (download) => download.copyWith(
          status: LibraryDownloadStatus.failed,
          error: error,
        ),
      );
      return null;
    } finally {
      _cancels.remove(key);
      if (temporary != null && await temporary.exists()) {
        await temporary.delete();
      }
    }
  }

  void cancel(String key) {
    if (_startingKeys.contains(key)) {
      _cancelStartingKeys.add(key);
      _remove(key);
      return;
    }
    final id = _systemIds.remove(key);
    if (id != null) {
      _removedIds.add(id);
      _remove(key);
      unawaited(_background!.remove(id));
      _schedulePoll();
      return;
    }
    final cancel = _cancels[key];
    if (cancel != null && !cancel.isCompleted) cancel.complete();
  }

  Future<DocumentFile?> retry(String key) async {
    final download = state[key];
    if (download == null || download.isActive) return null;
    return start(download.book, download.file);
  }

  /// Removes a finished or failed entry from the list.
  void dismiss(String key) {
    if (state[key]?.isActive ?? true) return;
    final id = _systemIds.remove(key);
    if (id != null) {
      _removedIds.add(id);
      unawaited(_background!.remove(id));
    }
    _remove(key);
  }

  void clearFinished() {
    if (!ref.mounted) return;
    for (final MapEntry(:key, :value) in state.entries) {
      if (!value.isActive) dismiss(key);
    }
    state = {
      for (final MapEntry(:key, :value) in state.entries)
        if (value.isActive) key: value,
    };
  }

  Future<DocumentFile?> _startSystem(LibraryBook book, LibraryFile file) async {
    final background = _background!;
    final key = file.key;
    _startingKeys.add(key);
    _set(
      key,
      LibraryDownload(
        book: book,
        file: file,
        status: LibraryDownloadStatus.downloading,
      ),
    );
    try {
      final previousId = _systemIds.remove(key);
      if (previousId != null) {
        _removedIds.add(previousId);
        await background.remove(previousId);
      }
      final task = await background.enqueue(book, file);
      if (_cancelStartingKeys.remove(key)) {
        _removedIds.add(task.id);
        await background.remove(task.id);
        return null;
      }
      _systemIds[key] = task.id;
      _schedulePoll();
      return null;
    } catch (error) {
      _update(
        key,
        (download) => download.copyWith(
          status: LibraryDownloadStatus.failed,
          error: error,
        ),
      );
      return null;
    } finally {
      _startingKeys.remove(key);
      _cancelStartingKeys.remove(key);
    }
  }

  /// Reconciles Android's durable queue with the app after a process restart.
  Future<void> refresh() => _refreshSystem();

  Future<void> _refreshSystem() {
    final active = _refreshFuture;
    if (active != null) return active;
    final next = _loadSystemTasks();
    _refreshFuture = next;
    next.whenComplete(() {
      if (identical(_refreshFuture, next)) _refreshFuture = null;
    });
    return next;
  }

  Future<void> _loadSystemTasks() async {
    if (!ref.mounted) return;
    final background = _background;
    if (background == null) return;
    var retry = false;
    try {
      final tasks = await background.list();
      if (!ref.mounted) return;
      for (final task in tasks) {
        final key = task.file.key;
        if (_removedIds.contains(task.id) || _startingKeys.contains(key)) {
          continue;
        }
        _systemIds[key] = task.id;
        final current = state[key];
        switch (task.status) {
          case BackgroundDownloadStatus.downloading:
            if (current?.status == LibraryDownloadStatus.downloading &&
                current?.progress == task.progress) {
              continue;
            }
            _set(
              key,
              LibraryDownload(
                book: task.book,
                file: task.file,
                status: LibraryDownloadStatus.downloading,
                progress: task.progress,
              ),
            );
          case BackgroundDownloadStatus.successful:
            if (!_importingIds.contains(task.id)) {
              if (current == null) {
                _set(
                  key,
                  LibraryDownload(
                    book: task.book,
                    file: task.file,
                    status: LibraryDownloadStatus.downloading,
                    progress: 1,
                  ),
                );
              }
              await _importSystem(task);
            }
          case BackgroundDownloadStatus.done:
            if (current?.status != LibraryDownloadStatus.done) {
              await _restoreImported(task);
            }
          case BackgroundDownloadStatus.failed:
            if (current?.status != LibraryDownloadStatus.failed) {
              _set(
                key,
                LibraryDownload(
                  book: task.book,
                  file: task.file,
                  status: LibraryDownloadStatus.failed,
                  error: const NetworkException('Download failed'),
                ),
              );
            }
        }
      }
    } catch (_) {
      // Keep the last known state; the next poll can recover a channel error.
      retry = true;
    } finally {
      _schedulePoll(force: retry);
    }
  }

  Future<void> _importSystem(BackgroundDownloadTask task) async {
    _importingIds.add(task.id);
    final background = _background!;
    final source = File(task.path);
    late final DocumentFile document;
    try {
      final opened = await source.open();
      final Uint8List header;
      try {
        header = await opened.read(LibraryFormat.headerLength);
      } finally {
        await opened.close();
      }
      if (!task.file.format.matchesHeader(header)) {
        throw LibraryInvalidFileException(task.file.format);
      }
      if (!ref.mounted) return;
      document = await ref
          .read(documentsProvider.notifier)
          .import(
            source.path,
            origin: const DocumentOrigin.app(),
            fileName: AggregatedLibraryRepository.fileNameFor(
              task.book,
              task.file,
            ),
          );
      await background.markImported(task.id, document.path);
    } catch (error) {
      if (!ref.mounted) return;
      try {
        await background.markFailed(task.id);
      } catch (_) {}
      if (ref.mounted) {
        _set(
          task.file.key,
          LibraryDownload(
            book: task.book,
            file: task.file,
            status: LibraryDownloadStatus.failed,
            error: error,
          ),
        );
      }
      return;
    } finally {
      _importingIds.remove(task.id);
      _schedulePoll();
    }
    if (!ref.mounted || _removedIds.contains(task.id)) return;
    _set(
      task.file.key,
      LibraryDownload(
        book: task.book,
        file: task.file,
        status: LibraryDownloadStatus.done,
        progress: 1,
        document: document,
      ),
    );
    _schedulePoll();
    try {
      await ref
          .read(achievementTallyProvider.notifier)
          .record(AchievementEvent.libraryDownload);
      await ref
          .read(notificationsProvider.notifier)
          .post(
            LibraryDocumentDownloaded(
              path: document.path,
              name: task.book.title,
            ),
          );
    } catch (_) {
      // Auxiliary updates must not turn an imported book into a failed job.
    }
  }

  Future<void> _restoreImported(BackgroundDownloadTask task) async {
    final path = task.importedPath;
    if (path == null) return;
    final file = File(path);
    final stat = await file.stat();
    if (!ref.mounted) return;
    final exists = stat.type == FileSystemEntityType.file;
    _set(
      task.file.key,
      LibraryDownload(
        book: task.book,
        file: task.file,
        status: exists
            ? LibraryDownloadStatus.done
            : LibraryDownloadStatus.failed,
        progress: exists ? 1 : null,
        error: exists ? null : const FileSystemException('Document is missing'),
        document: exists
            ? DocumentFile(
                path: path,
                name: file.uri.pathSegments.last,
                type: DocumentType.fromPath(path),
                sizeBytes: stat.size,
                modifiedAt: stat.modified,
              )
            : null,
      ),
    );
  }

  void _schedulePoll({bool force = false}) {
    _poll?.cancel();
    if (!ref.mounted ||
        (!force && !state.values.any((download) => download.isActive))) {
      return;
    }
    _poll = Timer(const Duration(seconds: 2), _refreshSystem);
  }

  void _progress(String key, double? progress) {
    final current = state[key];
    if (current == null || !current.isActive) return;
    final previous = current.progress;
    // Rebuild at most once per percent.
    if (progress != null &&
        previous != null &&
        progress < 1 &&
        (progress - previous).abs() < 0.01) {
      return;
    }
    _update(key, (download) => download.copyWith(progress: progress));
  }

  void _set(String key, LibraryDownload download) {
    if (!ref.mounted) return;
    state = {...state, key: download};
  }

  void _update(String key, LibraryDownload Function(LibraryDownload) change) {
    final current = state[key];
    if (current != null) _set(key, change(current));
  }

  void _remove(String key) {
    if (!ref.mounted) return;
    state = {...state}..remove(key);
  }
}

final libraryDownloadsProvider =
    NotifierProvider<LibraryDownloadsNotifier, Map<String, LibraryDownload>>(
      LibraryDownloadsNotifier.new,
    );

/// Number of downloads currently running.
final activeLibraryDownloadsProvider = Provider<int>(
  (ref) => ref
      .watch(libraryDownloadsProvider)
      .values
      .where((download) => download.isActive)
      .length,
);

/// Combined progress of running downloads (0..1), `null` while any size is
/// unknown or nothing is running.
final libraryDownloadsProgressProvider = Provider<double?>((ref) {
  final active = [
    for (final download in ref.watch(libraryDownloadsProvider).values)
      if (download.isActive) download.progress,
  ];
  if (active.isEmpty || active.contains(null)) return null;
  return active.fold<double>(0, (sum, value) => sum + value!) / active.length;
});
