import 'package:reader_documents/features/documents/data/models/document_file.dart';

final class ThumbnailMemoryCache<T> {
  ThumbnailMemoryCache(this._load, {this._capacity = 48});

  final Future<T> Function(String path) _load;
  final int _capacity;
  final _entries = <String, Future<T>>{};

  Future<T> of(DocumentFile file) {
    final key = '${file.path}:${file.modifiedAt.millisecondsSinceEpoch}';
    final entry = _entries.remove(key) ?? _load(file.path);
    _entries[key] = entry;
    if (_entries.length > _capacity) _entries.remove(_entries.keys.first);
    return entry;
  }
}
