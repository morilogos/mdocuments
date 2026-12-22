import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:reader_documents/features/achievements/application/achievement_tally_notifier.dart';
import 'package:reader_documents/features/achievements/data/achievement_tally_repository.dart';
import 'package:reader_documents/features/documents/application/documents_providers.dart';
import 'package:reader_documents/features/documents/data/models/document_file.dart';
import 'package:reader_documents/features/documents/data/models/document_origin.dart';
import 'package:reader_documents/features/notifications/application/notifications_notifier.dart';
import 'package:reader_documents/features/notifications/data/notification_event.dart';

import '../data/models/library_book.dart';
import '../data/network/network_client.dart';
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

  @override
  Map<String, LibraryDownload> build() {
    ref.onDispose(() {
      for (final cancel in _cancels.values) {
        if (!cancel.isCompleted) cancel.complete();
      }
    });
    return const {};
  }

  /// Starts downloading [file] in the background and returns immediately
  /// after registering it. The returned future completes with the imported
  /// document, or `null` when cancelled or failed — failures are recorded
  /// in the state, never thrown, so callers may ignore the future.
  Future<DocumentFile?> start(LibraryBook book, LibraryFile file) async {
    final key = file.key;
    if (state[key]?.isActive ?? false) return null;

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
    _remove(key);
  }

  void clearFinished() {
    if (!ref.mounted) return;
    state = {
      for (final MapEntry(:key, :value) in state.entries)
        if (value.isActive) key: value,
    };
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
