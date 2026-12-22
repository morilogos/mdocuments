import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:reader_documents/features/documents/data/device/device_documents.dart';
import 'package:reader_documents/features/documents/data/models/document_file.dart';
import 'package:reader_documents/features/documents/data/models/tag_color.dart';
import 'package:reader_documents/features/documents/data/repositories/bookmarks_repository.dart';
import 'package:reader_documents/core/storage/document_keys.dart';
import 'package:reader_documents/features/documents/data/repositories/document_arrivals_repository.dart';
import 'package:reader_documents/features/documents/data/repositories/document_data_stores.dart';
import 'package:reader_documents/features/documents/data/repositories/document_origins_repository.dart';
import 'package:reader_documents/features/documents/data/repositories/document_titles_repository.dart';
import 'package:reader_documents/features/documents/data/repositories/documents_repository.dart';
import 'package:reader_documents/features/documents/data/repositories/favorites_repository.dart';
import 'package:reader_documents/features/documents/data/repositories/highlights_repository.dart';
import 'package:reader_documents/features/documents/data/repositories/reading_offset_repository.dart';
import 'package:reader_documents/features/documents/data/repositories/reading_progress_repository.dart';
import 'package:reader_documents/features/documents/data/conversion/cached_pdf_projection.dart';
import 'package:reader_documents/features/documents/data/conversion/deferred_pdf_converter.dart';
import 'package:reader_documents/features/documents/data/conversion/docx_creator/docx_creator_pdf_converter.dart';
import 'package:reader_documents/features/documents/data/conversion/fonts/asset_font_library.dart';
import 'package:reader_documents/features/documents/data/conversion/file_converted_pdf_cache.dart';
import 'package:reader_documents/features/documents/data/conversion/isolate_pdf_converter.dart';
import 'package:reader_documents/features/documents/data/conversion/pdf_projection.dart';
import 'package:reader_documents/features/documents/data/repositories/page_count_repository.dart';
import 'package:reader_documents/features/documents/data/repositories/read_marks_repository.dart';
import 'package:reader_documents/features/documents/data/repositories/recently_opened_repository.dart';
import 'package:reader_documents/features/documents/data/repositories/tag_definitions_repository.dart';
import 'package:reader_documents/features/documents/data/repositories/tags_repository.dart';

import '../notifiers/document_titles_notifier.dart';
import '../notifiers/documents_notifier.dart';
import '../notifiers/favorites_notifier.dart';
import '../notifiers/read_marks_notifier.dart';
import '../notifiers/recently_opened_notifier.dart';
import '../notifiers/tag_definitions_notifier.dart';
import '../notifiers/tags_notifier.dart';
import 'document_filter.dart';
import 'document_stats.dart';

final documentsRepositoryProvider = Provider<DocumentsRepository>(
  (ref) => const DocumentsRepository(),
);

final documentOriginsRepositoryProvider = Provider<DocumentOriginsRepository>(
  (ref) => const DocumentOriginsRepository(),
);

final deviceDocumentsProvider = Provider<DeviceDocuments>(
  (ref) => DeviceDocuments.forPlatform(),
);

/// Every per-document store; cleared when a document is deleted.
final documentDataStoresProvider = Provider<List<DocumentScopedStore>>(
  (ref) => documentDataStores,
);

final readingProgressRepositoryProvider = Provider<ReadingProgressRepository>(
  (ref) => const ReadingProgressRepository(),
);

final pageCountRepositoryProvider = Provider<PageCountRepository>(
  (ref) => const PageCountRepository(),
);

final readingOffsetRepositoryProvider = Provider<ReadingOffsetRepository>(
  (ref) => const ReadingOffsetRepository(),
);

final docxPdfProjectionProvider = Provider<PdfProjection>(
  (ref) => CachedPdfProjection(
    converter: DeferredPdfConverter(
      id: DocxCreatorPdfConverter.pipelineId,
      create: () async => IsolatePdfConverter(
        DocxCreatorPdfConverter(fonts: await const AssetFontLibrary().load()),
      ),
    ),
    cache: FileConvertedPdfCache(resolveDirectory: docxPdfCacheDirectory),
  ),
);

// The support directory keeps generated PDFs out of the document library.
Future<Directory> docxPdfCacheDirectory() async {
  final root = await getApplicationSupportDirectory();
  return Directory(p.join(root.path, 'docx_pdf_cache')).create(recursive: true);
}

final highlightsRepositoryProvider = Provider<HighlightsRepository>(
  (ref) => const HighlightsRepository(),
);

final bookmarksRepositoryProvider = Provider<BookmarksRepository>(
  (ref) => const BookmarksRepository(),
);

final tagsRepositoryProvider = Provider<TagsRepository>(
  (ref) => const TagsRepository(),
);

final tagDefinitionsRepositoryProvider = Provider<TagDefinitionsRepository>(
  (ref) => const TagDefinitionsRepository(),
);

final documentTitlesRepositoryProvider = Provider<DocumentTitlesRepository>(
  (ref) => const DocumentTitlesRepository(),
);

final favoritesRepositoryProvider = Provider<FavoritesRepository>(
  (ref) => const FavoritesRepository(),
);

final readMarksRepositoryProvider = Provider<ReadMarksRepository>(
  (ref) => const ReadMarksRepository(),
);

final documentArrivalsRepositoryProvider = Provider<DocumentArrivalsRepository>(
  (ref) => const DocumentArrivalsRepository(),
);

final recentlyOpenedRepositoryProvider = Provider<RecentlyOpenedRepository>(
  (ref) => const RecentlyOpenedRepository(),
);

final documentFilterProvider = StateProvider<DocumentFilter>(
  (ref) => const DocumentFilter(),
);

final tagColorProvider = Provider.family<TagColor, String>((ref, name) {
  final definitions = ref.watch(tagDefinitionsProvider).value ?? const [];
  for (final definition in definitions) {
    if (definition.name == name) return definition.color;
  }
  return TagColor.gray;
});

final documentTagsProvider = Provider.family<List<String>, String>((
  ref,
  documentPath,
) {
  final tags = ref.watch(tagsProvider).value;
  return tags?[documentPath] ?? const [];
});

final documentTitleProvider = Provider.family<String?, String>((
  ref,
  documentPath,
) {
  final titles = ref.watch(documentTitlesProvider).value;
  return titles?[documentPath];
});

final isFavoriteProvider = Provider.family<bool, String>((ref, documentPath) {
  final favorites = ref.watch(favoritesProvider).value;
  return favorites?.contains(documentPath) ?? false;
});

final readDocumentPathsProvider = Provider<Set<String>>((ref) {
  final marks = ref.watch(readMarksProvider).value ?? const {};
  return {
    for (final MapEntry(key: path, value: mark) in marks.entries)
      if (mark.read) path,
  };
});

final isReadProvider = Provider.family<bool, String>(
  (ref, documentPath) =>
      ref.watch(readDocumentPathsProvider).contains(documentPath),
);

final readDocumentCountProvider = Provider<int>((ref) {
  final documents = ref.watch(documentsProvider).value ?? const [];
  final read = ref.watch(readDocumentPathsProvider);
  return documents.where((file) => read.contains(file.path)).length;
});

final filteredDocumentsProvider = Provider<AsyncValue<List<DocumentFile>>>((
  ref,
) {
  final filter = ref.watch(documentFilterProvider);
  final documents = ref.watch(documentsProvider);
  final query = filter.query.trim().toLowerCase();

  final read = ref.watch(readDocumentPathsProvider);
  return documents.whenData(
    (files) => files.where((file) {
      if (!filter.matches(file.type)) return false;
      if (!filter.matchesReadState(read.contains(file.path))) return false;
      if (filter.tags.isNotEmpty) {
        final fileTags = ref.watch(documentTagsProvider(file.path));
        if (!filter.tags.any(fileTags.contains)) return false;
      }
      if (query.isEmpty) return true;
      final title = ref.watch(documentTitleProvider(file.path)) ?? file.name;
      return title.toLowerCase().contains(query);
    }).toList(),
  );
});

final favoriteDocumentsProvider = Provider<AsyncValue<List<DocumentFile>>>((
  ref,
) {
  final documents = ref.watch(documentsProvider);
  final favorites = ref.watch(favoritesProvider).value ?? const {};

  return documents.whenData(
    (files) => files.where((file) => favorites.contains(file.path)).toList(),
  );
});

final favoriteCandidatesProvider = Provider<List<DocumentFile>>((ref) {
  final documents = ref.watch(documentsProvider).value ?? const [];
  final favorites = ref.watch(favoritesProvider).value ?? const {};

  return [
    for (final file in documents)
      if (!favorites.contains(file.path)) file,
  ];
});

/// The saved reading-progress page for a document, or `null` if it's never
/// been opened (or nothing was saved yet). [readingFractionProvider] combines
/// it with [pageCountProvider] into a fraction.
final lastReadingProgressPageProvider = FutureProvider.family<int?, String>(
  (ref, documentPath) =>
      ref.watch(readingProgressRepositoryProvider).load(documentPath),
);

/// Scroll fraction for continuous documents, including legacy DOCX progress
/// that the viewer migrates to a page number on first open.
final lastReadingOffsetProvider = FutureProvider.family<double?, String>(
  (ref, documentPath) =>
      ref.watch(readingOffsetRepositoryProvider).load(documentPath),
);

final pageCountProvider = FutureProvider.family<int?, String>(
  (ref, documentPath) =>
      ref.watch(pageCountRepositoryProvider).load(documentPath),
);

final readingFractionProvider = Provider.family<double?, String>((
  ref,
  documentPath,
) {
  final offset = ref.watch(lastReadingOffsetProvider(documentPath)).value;
  if (offset != null) return offset.clamp(0.0, 1.0);
  final page = ref.watch(lastReadingProgressPageProvider(documentPath)).value;
  final count = ref.watch(pageCountProvider(documentPath)).value;
  if (page == null || count == null || count <= 0) return null;
  return (page / count).clamp(0.0, 1.0);
});

const recentDocumentsLimit = 4;

final recentDocumentsProvider = Provider<AsyncValue<List<DocumentFile>>>((ref) {
  final documents = ref.watch(documentsProvider);
  final history = ref.watch(recentlyOpenedProvider);
  if (!history.hasValue && !history.hasError) return const AsyncLoading();
  final recentlyOpened = history.value ?? const {};

  return documents.whenData((files) {
    final opened =
        files.where((file) => recentlyOpened.containsKey(file.path)).toList()
          ..sort(
            (a, b) =>
                recentlyOpened[b.path]!.compareTo(recentlyOpened[a.path]!),
          );
    return opened.take(recentDocumentsLimit).toList();
  });
});

final mostRecentDocumentProvider = Provider<AsyncValue<DocumentFile?>>((ref) {
  final recent = ref.watch(recentDocumentsProvider);
  final read = ref.watch(readDocumentPathsProvider);
  return recent.whenData(
    (files) => files.where((file) => !read.contains(file.path)).firstOrNull,
  );
});

final documentStatsProvider = Provider<AsyncValue<DocumentStats>>(
  (ref) => ref.watch(documentsProvider).whenData(DocumentStats.from),
);
