import 'package:reader_documents/core/storage/document_keys.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'audio_speed_repository.dart';
import 'bookmarks_repository.dart';
import 'document_arrivals_repository.dart';
import 'document_origins_repository.dart';
import 'document_titles_repository.dart';
import 'documents_repository.dart';
import 'favorites_repository.dart';
import 'highlights_repository.dart';
import 'page_count_repository.dart';
import 'read_marks_repository.dart';
import 'reading_offset_repository.dart';
import 'reading_progress_repository.dart';
import 'recently_opened_repository.dart';
import 'tags_repository.dart';
import 'video_speed_repository.dart';

/// Every store that keeps data about one document. A new per-document store
/// must be listed here, or its data survives the document's deletion and
/// skips the key migration.
const List<DocumentScopedStore> documentDataStores = [
  AudioSpeedRepository(),
  BookmarksRepository(),
  DocumentArrivalsRepository(),
  DocumentOriginsRepository(),
  DocumentTitlesRepository(),
  FavoritesRepository(),
  HighlightsRepository(),
  PageCountRepository(),
  ReadMarksRepository(),
  ReadingOffsetRepository(),
  ReadingProgressRepository(),
  RecentlyOpenedRepository(),
  TagsRepository(),
  VideoSpeedRepository(),
];

/// Points [DocumentKeys] at the library folder and moves data saved under
/// absolute paths to library-relative keys. Must run before anything reads
/// per-document data.
Future<void> prepareDocumentKeys() async {
  final library = await const DocumentsRepository().resolveDirectory();
  DocumentKeys.useRoot(library.path);
  await DocumentKeys.migrate(await SharedPreferences.getInstance(), [
    for (final store in documentDataStores) store.keyPrefix,
  ]);
}
