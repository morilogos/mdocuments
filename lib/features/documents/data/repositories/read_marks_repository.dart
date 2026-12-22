import 'package:reader_documents/core/storage/json_document_store.dart';

import '../models/read_mark.dart';

class ReadMarksRepository extends JsonDocumentStore<ReadMark> {
  const ReadMarksRepository();

  @override
  String get keyPrefix => 'document_read.';

  @override
  Object? encode(ReadMark value) => value.toJson();

  @override
  ReadMark decode(Object? json) => ReadMark.fromJson(json);
}
