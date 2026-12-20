import 'package:reader_documents/core/storage/json_document_store.dart';

class DocumentArrivalsRepository extends JsonDocumentStore<DateTime> {
  const DocumentArrivalsRepository();

  @override
  String get keyPrefix => 'document_arrival.';

  @override
  Object? encode(DateTime value) => value.toIso8601String();

  @override
  DateTime decode(Object? json) => DateTime.parse(json as String);
}
