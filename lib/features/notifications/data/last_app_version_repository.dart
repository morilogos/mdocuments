import 'package:reader_documents/core/storage/json_global_store.dart';

class LastAppVersionRepository extends JsonGlobalStore<String> {
  const LastAppVersionRepository();

  @override
  String get key => 'notifications.lastAppVersion';

  @override
  Object? encode(String value) => value;

  @override
  String decode(Object? json) => json! as String;
}
