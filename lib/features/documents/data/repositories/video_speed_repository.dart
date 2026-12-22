import 'package:reader_documents/core/storage/primitive_document_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

class VideoSpeedRepository extends PrimitiveDocumentStore<double> {
  const VideoSpeedRepository();

  @override
  String get keyPrefix => 'video.speed.';

  @override
  double? read(SharedPreferences prefs, String key) => prefs.getDouble(key);

  @override
  Future<void> write(SharedPreferences prefs, String key, double value) =>
      prefs.setDouble(key, value);
}
