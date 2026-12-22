import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:reader_documents/features/documents/data/models/read_mark.dart';

import '../providers/documents_providers.dart';

class ReadMarksNotifier extends AsyncNotifier<Map<String, ReadMark>> {
  ReadMarksNotifier({DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final DateTime Function() _clock;

  @override
  Future<Map<String, ReadMark>> build() =>
      ref.read(readMarksRepositoryProvider).loadAll();

  ReadMark? markOf(String documentPath) => state.value?[documentPath];

  Future<void> mark(String documentPath, {required bool read}) => _save(
    documentPath,
    ReadMark(read: read, source: ReadMarkSource.manual, at: _clock()),
  );

  Future<bool> finish(String documentPath) async {
    if ((await future).containsKey(documentPath)) return false;
    await _save(
      documentPath,
      ReadMark(read: true, source: ReadMarkSource.auto, at: _clock()),
    );
    return true;
  }

  Future<void> restore(String documentPath, ReadMark? previous) async {
    if (previous != null) return _save(documentPath, previous);
    await ref.read(readMarksRepositoryProvider).clear(documentPath);
    state = AsyncData({...?state.value}..remove(documentPath));
  }

  Future<void> _save(String documentPath, ReadMark mark) async {
    await ref.read(readMarksRepositoryProvider).save(documentPath, mark);
    state = AsyncData({...?state.value, documentPath: mark});
  }
}

final readMarksProvider =
    AsyncNotifierProvider<ReadMarksNotifier, Map<String, ReadMark>>(
      ReadMarksNotifier.new,
    );
