import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:reader_documents/features/documents/data/models/document_file.dart';
import 'package:reader_documents/features/documents/data/models/document_origin.dart';
import 'package:reader_documents/features/documents/data/models/document_removal.dart';
import 'package:reader_documents/features/notifications/application/notifications_notifier.dart';

import '../providers/documents_providers.dart';
import 'document_arrivals_notifier.dart';
import 'document_titles_notifier.dart';
import 'favorites_notifier.dart';
import 'read_marks_notifier.dart';
import 'recently_opened_notifier.dart';
import 'tags_notifier.dart';

class DocumentsNotifier extends AsyncNotifier<List<DocumentFile>> {
  int _refreshRevision = 0;

  @override
  Future<List<DocumentFile>> build() =>
      ref.read(documentsRepositoryProvider).list();

  Future<void> refresh() async {
    final revision = ++_refreshRevision;
    final result = await AsyncValue.guard(
      () => ref.read(documentsRepositoryProvider).list(),
    );
    if (ref.mounted && revision == _refreshRevision) state = result;
  }

  Future<DocumentFile> import(
    String sourcePath, {
    required DocumentOrigin origin,
    bool consumeSource = false,
    String? fileName,
  }) async {
    final origins = ref.read(documentOriginsRepositoryProvider);
    final device = ref.read(deviceDocumentsProvider);
    final DocumentFile file;
    try {
      file = await ref
          .read(documentsRepositoryProvider)
          .import(sourcePath, consumeSource: consumeSource, fileName: fileName);
    } catch (_) {
      final uri = origin.originalUri;
      if (uri != null) await device.forgetOriginal(uri);
      rethrow;
    }
    final change = await origins.record(file.path, origin);
    for (final uri in change.releasedUris) {
      await device.forgetOriginal(uri);
    }
    await _recordArrival(file.path);
    await refresh();
    return file;
  }

  Future<void> _recordArrival(String path) async {
    final opened = await ref.read(recentlyOpenedProvider.future);
    if (opened.containsKey(path)) return;
    await ref.read(documentArrivalsProvider.notifier).record(path);
  }

  Future<DocumentRemovalResult> remove(DocumentRemoval removal) async {
    final repo = ref.read(documentsRepositoryProvider);
    final origins = ref.read(documentOriginsRepositoryProvider);
    final device = ref.read(deviceDocumentsProvider);
    final stores = ref.read(documentDataStoresProvider);
    var keptOriginals = 0;
    for (final path in removal.paths) {
      final originalUri = (await origins.originOf(path)).originalUri;
      if (originalUri != null) {
        if (!removal.deleteOriginals) {
          await device.forgetOriginal(originalUri);
        } else if (!await device.deleteOriginal(originalUri)) {
          keptOriginals++;
        }
      }
      await repo.delete(path);
      for (final store in stores) {
        await store.clear(path);
      }
      ref
        ..invalidate(lastReadingProgressPageProvider(path))
        ..invalidate(lastReadingOffsetProvider(path))
        ..invalidate(pageCountProvider(path));
    }
    ref
      ..invalidate(documentArrivalsProvider)
      ..invalidate(favoritesProvider)
      ..invalidate(readMarksProvider)
      ..invalidate(tagsProvider)
      ..invalidate(recentlyOpenedProvider)
      ..invalidate(documentTitlesProvider);
    await ref
        .read(notificationsProvider.notifier)
        .forgetDocuments(removal.paths);
    await refresh();
    return DocumentRemovalResult(keptOriginals: keptOriginals);
  }
}

final documentsProvider =
    AsyncNotifierProvider<DocumentsNotifier, List<DocumentFile>>(
      DocumentsNotifier.new,
    );
