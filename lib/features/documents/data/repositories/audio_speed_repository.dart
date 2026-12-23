import 'package:reader_documents/core/storage/primitive_document_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AudioSpeedRepository extends PrimitiveDocumentStore<double> {
  const AudioSpeedRepository();

  @override
  String get keyPrefix => 'audio.speed.';

  @override
  double? read(SharedPreferences prefs, String key) => prefs.getDouble(key);

  @override
  Future<void> write(SharedPreferences prefs, String key, double value) =>
      prefs.setDouble(key, value);
}
