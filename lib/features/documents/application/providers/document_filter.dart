import 'package:reader_documents/features/documents/data/models/document_file.dart';

enum DocumentReadState { unread, read }

class DocumentFilter {
  const DocumentFilter([
    this.types = const {},
    this.query = '',
    this.tags = const {},
    this.readState,
  ]);

  final Set<DocumentType> types;
  final String query;
  final Set<String> tags;
  final DocumentReadState? readState;

  bool get isEmpty => types.isEmpty && tags.isEmpty && readState == null;

  bool selects(DocumentType type) => types.contains(type);

  bool selectsTag(String tag) => tags.contains(tag);

  bool selectsReadState(DocumentReadState state) => readState == state;

  bool matches(DocumentType type) => types.isEmpty || types.contains(type);

  bool matchesReadState(bool read) => switch (readState) {
    null => true,
    DocumentReadState.read => read,
    DocumentReadState.unread => !read,
  };

  DocumentFilter toggle(DocumentType type) => selects(type)
      ? DocumentFilter(types.difference({type}), query, tags, readState)
      : DocumentFilter(types.union({type}), query, tags, readState);

  DocumentFilter toggleTag(String tag) => selectsTag(tag)
      ? DocumentFilter(types, query, tags.difference({tag}), readState)
      : DocumentFilter(types, query, tags.union({tag}), readState);

  DocumentFilter toggleReadState(DocumentReadState state) => DocumentFilter(
    types,
    query,
    tags,
    selectsReadState(state) ? null : state,
  );

  /// Replaces the active tag filter with just [tag] — used when jumping in
  /// from outside the Documents tab (e.g. Home's "browse by tag"), where a
  /// single fresh selection reads better than accumulating onto whatever was
  /// already filtered.
  DocumentFilter withTag(String tag) =>
      DocumentFilter(types, query, {tag}, readState);

  DocumentFilter withQuery(String query) =>
      DocumentFilter(types, query, tags, readState);

  DocumentFilter clear() => DocumentFilter(const {}, query, const {});
}
