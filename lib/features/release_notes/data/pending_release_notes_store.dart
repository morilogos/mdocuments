import 'package:reader_documents/core/storage/json_global_store.dart';

class PendingReleaseNotesStore extends JsonGlobalStore<String> {
  const PendingReleaseNotesStore();

  @override
  String get key => 'releaseNotes.pendingSince';

  @override
  Object? encode(String value) => value;

  @override
  String decode(Object? json) => json! as String;
}
