import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:reader_documents/features/documents/data/models/document_freshness.dart';

import '../providers/documents_providers.dart';

class DocumentArrivalsNotifier extends AsyncNotifier<Map<String, DateTime>> {
  @override
  Future<Map<String, DateTime>> build() async {
    final repository = ref.read(documentArrivalsRepositoryProvider);
    final freshness = DocumentFreshness(DateTime.now());
    final arrivals = await repository.loadAll();
    final stale = [
      for (final MapEntry(:key, :value) in arrivals.entries)
        if (!freshness.isFresh(value)) key,
    ];
    for (final path in stale) {
      await repository.clear(path);
    }
    return {
      for (final MapEntry(:key, :value) in arrivals.entries)
        if (!stale.contains(key)) key: value,
    };
  }

  Future<void> record(String documentPath) async {
    final current = await future;
    if (current.containsKey(documentPath)) return;
    final arrivedAt = DateTime.now();
    await ref
        .read(documentArrivalsRepositoryProvider)
        .save(documentPath, arrivedAt);
    state = AsyncData({...current, documentPath: arrivedAt});
  }

  Future<void> markSeen(String documentPath) async {
    final current = await future;
    if (!current.containsKey(documentPath)) return;
    await ref.read(documentArrivalsRepositoryProvider).clear(documentPath);
    state = AsyncData({...current}..remove(documentPath));
  }
}

final documentArrivalsProvider =
    AsyncNotifierProvider<DocumentArrivalsNotifier, Map<String, DateTime>>(
      DocumentArrivalsNotifier.new,
    );

final isNewDocumentProvider = Provider.family<bool, String>((
  ref,
  documentPath,
) {
  final arrivals = ref.watch(documentArrivalsProvider).value;
  return DocumentFreshness(DateTime.now()).isFresh(arrivals?[documentPath]);
});
