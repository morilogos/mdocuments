import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:reader_documents/core/storage/memory_cache.dart';

import '../data/api/arxiv/arxiv_library_api.dart';
import '../data/api/internet_archive/internet_archive_library_api.dart';
import '../data/api/library_api.dart';
import '../data/device/background_library_downloads.dart';
import '../data/models/library_book.dart';
import '../data/network/dio/dio_network_client.dart';
import '../data/network/network_client.dart';
import '../data/repositories/aggregated_library_repository.dart';
import '../data/repositories/cached_library_repository.dart';
import '../data/repositories/library_repository.dart';

/// The composition root of the library feature — the only place that picks
/// concrete classes. Everything else depends on [NetworkClient],
/// [LibraryApi] and [LibraryRepository].
final networkClientProvider = Provider<NetworkClient>((ref) {
  final client = DioNetworkClient();
  ref.onDispose(client.close);
  return client;
});

/// Public, key-less book APIs aggregated by [libraryRepositoryProvider].
/// Add a source by appending its [LibraryApi] here.
final libraryApisProvider = Provider<List<LibraryApi>>((ref) {
  final network = ref.watch(networkClientProvider);
  return [InternetArchiveLibraryApi(network), ArxivLibraryApi(network)];
});

final _cachedLibraryRepositoryProvider = Provider<CachedLibraryRepository>(
  (ref) => CachedLibraryRepository(
    AggregatedLibraryRepository(
      apis: ref.watch(libraryApisProvider),
      network: ref.watch(networkClientProvider),
      downloadDirectory: libraryDownloadDirectory,
    ),
  ),
);

/// Aggregated APIs behind an in-memory TTL cache.
final libraryRepositoryProvider = Provider<LibraryRepository>(
  (ref) => ref.watch(_cachedLibraryRepositoryProvider),
);

final backgroundLibraryDownloadsProvider =
    Provider<BackgroundLibraryDownloads?>(
      (ref) => Platform.isAndroid ? const AndroidLibraryDownloads() : null,
    );

/// The library's in-memory cache, cleared by Settings → Clear cache.
final libraryMemoryCacheProvider = Provider<MemoryCache>(
  (ref) => ref.watch(_cachedLibraryRepositoryProvider),
);

/// Temporary storage for the in-process download fallback. Android's
/// DownloadManager uses its own durable directory instead.
///
/// Not the temporary directory: "Clear cache" empties that, which would
/// break downloads in progress. Leftovers of a crashed session are removed
/// the first time the directory is used.
Future<Directory> libraryDownloadDirectory() => _downloadDirectory ??=
    _prepareDownloadDirectory().catchError((Object error) {
      _downloadDirectory = null; // let the next download try again
      throw error;
    });

Future<Directory>? _downloadDirectory;

Future<Directory> _prepareDownloadDirectory() async {
  final root = await getApplicationSupportDirectory();
  final directory = Directory(p.join(root.path, 'library_downloads'));
  if (await directory.exists()) await directory.delete(recursive: true);
  return directory.create(recursive: true);
}

/// Downloadable files of a book, fetched when its sheet opens.
final libraryFilesProvider = FutureProvider.autoDispose
    .family<List<LibraryFile>, LibraryBook>(
      (ref, book) => ref.watch(libraryRepositoryProvider).files(book),
    );
